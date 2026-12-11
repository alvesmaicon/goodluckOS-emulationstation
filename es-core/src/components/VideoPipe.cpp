#include "components/VideoPipe.h"

#include "components/VideoVlcComponent.h"
#include "utils/FileSystemUtil.h"
#include "Paths.h"

#include <fcntl.h>
#include <signal.h>
#include <spawn.h>
#include <sys/wait.h>
#include <unistd.h>

#include <algorithm>
#include <cerrno>
#include <cstdlib>
#include <cstring>
#include <mutex>
#include <set>

extern char** environ;

namespace
{
	std::mutex gPipesLock;
	std::set<VideoPipe*> gPipes;
}

VideoPipe::VideoPipe(VideoContext* context, const std::string& path, int maxWidth, int maxHeight) :
	mContext(context), mPid(-1), mFd(-1), mBuffer(65536), mPos(0), mLen(0), mFrames(0), mWidth(0), mHeight(0), mEnded(false)
{
	std::string ffmpeg = Paths::getExePath() + "/ffmpeg";
	if (!Utils::FileSystem::exists(ffmpeg))
		ffmpeg = "ffmpeg";

	// no larger than the theme draws it, nor than the clip itself; -re plays it at its own pace. On the A33 the
	// scaler costs as much as the decoder: fast_bilinear halves it, and so the decoder skips the deblocking
	const std::string w = std::to_string(std::max(maxWidth, 16)), h = std::to_string(std::max(maxHeight, 16));
	const std::string vf = "scale=w='min(iw," + w + ")':h='min(ih," + h + ")':force_original_aspect_ratio=decrease:flags=fast_bilinear";
	const char* argv[] = { ffmpeg.c_str(), "-nostdin", "-loglevel", "quiet", "-threads", "2", "-skip_loop_filter", "all",
		"-flags2", "+fast", "-re", "-i", path.c_str(),
		"-map", "0:v:0", "-an", "-sn", "-dn", "-vf", vf.c_str(), "-pix_fmt", "rgba", "-c:v", "pam", "-f", "image2pipe", "-", nullptr };

	int fds[2];
	if (pipe2(fds, O_CLOEXEC) != 0)
	{
		mEnded = true;
		return;
	}

	posix_spawn_file_actions_t actions;
	posix_spawn_file_actions_init(&actions);
	posix_spawn_file_actions_addopen(&actions, STDIN_FILENO, "/dev/null", O_RDONLY, 0);
	posix_spawn_file_actions_adddup2(&actions, fds[1], STDOUT_FILENO);
	posix_spawn_file_actions_addopen(&actions, STDERR_FILENO, "/dev/null", O_WRONLY, 0);
	// ES's own signal handling isn't ffmpeg's
	posix_spawnattr_t attr;
	posix_spawnattr_init(&attr);
	sigset_t defaults, none;
	sigemptyset(&defaults);
	for (int sig : { SIGPIPE, SIGTERM, SIGINT, SIGHUP, SIGCHLD })
		sigaddset(&defaults, sig);
	sigemptyset(&none);
	posix_spawnattr_setsigdefault(&attr, &defaults);
	posix_spawnattr_setsigmask(&attr, &none);
	posix_spawnattr_setflags(&attr, POSIX_SPAWN_SETSIGDEF | POSIX_SPAWN_SETSIGMASK);
	if (posix_spawnp(&mPid, argv[0], &actions, &attr, (char* const*)argv, environ) != 0)
		mPid = -1;
	posix_spawnattr_destroy(&attr);
	posix_spawn_file_actions_destroy(&actions);
	close(fds[1]);

	if (mPid <= 0)
	{
		close(fds[0]);
		mEnded = true;
		return;
	}

	mFd = fds[0];
	{
		std::lock_guard<std::mutex> lock(gPipesLock);
		gPipes.insert(this);
	}
	mThread = std::thread(&VideoPipe::run, this);
}

VideoPipe::~VideoPipe()
{
	{
		std::lock_guard<std::mutex> lock(gPipesLock);
		gPipes.erase(this);
	}
	kill();
	if (mThread.joinable())
		mThread.join();
	if (mFd >= 0)
		close(mFd);
}

void VideoPipe::kill()
{
	if (mPid <= 0)
		return;

	::kill(mPid, SIGKILL);
	waitpid(mPid, nullptr, 0);
	mPid = -1;
}

void VideoPipe::stopAll()
{
	std::lock_guard<std::mutex> lock(gPipesLock);
	for (auto pipe : gPipes)
		pipe->kill();
}

// Each frame goes whole into a third buffer, then takes the place of the back surface: the lock is held only for that
void VideoPipe::run()
{
	unsigned char* spare = nullptr;
	int w, h;
	while (readHeader(w, h))
	{
		const size_t size = (size_t)w * h * 4;
		if (spare == nullptr)
		{
			std::lock(mContext->mutexes[0], mContext->mutexes[1]);
			for (int i = 0; i < 2; i++)
			{
				delete[] mContext->surfaces[i];
				mContext->surfaces[i] = new unsigned char[size];
				mContext->hasFrame[i] = false;
			}
			mContext->mutexes[0].unlock();
			mContext->mutexes[1].unlock();
			spare = new unsigned char[size];
			mWidth = w;
			mHeight = h;
		}
		else if (w != mWidth || h != mHeight)
			break;

		if (!readFully(spare, size))
			break;

		const int frame = mContext->surfaceId ^ 1;
		{
			std::lock_guard<std::mutex> lock(mContext->mutexes[frame]);
			std::swap(mContext->surfaces[frame], spare);
			mContext->surfaceId = frame;
			mContext->hasFrame[frame] = true;
		}
		mFrames++;
	}
	delete[] spare;
	mEnded = true;
}

int VideoPipe::next()
{
	if (mPos == mLen)
	{
		ssize_t n;
		do
			n = read(mFd, mBuffer.data(), mBuffer.size());
		while (n < 0 && errno == EINTR);

		if (n <= 0)
			return -1;

		mPos = 0;
		mLen = (size_t)n;
	}
	return mBuffer[mPos++];
}

bool VideoPipe::readFully(unsigned char* to, size_t size)
{
	size_t have = std::min(size, mLen - mPos);
	memcpy(to, mBuffer.data() + mPos, have);
	mPos += have;
	while (have < size)
	{
		const ssize_t n = read(mFd, to + have, size - have);
		if (n < 0 && errno == EINTR)
			continue;
		if (n <= 0)
			return false;
		have += (size_t)n;
	}
	return true;
}

// P7, then WIDTH, HEIGHT, DEPTH, MAXVAL and TUPLTYPE lines, up to ENDHDR
bool VideoPipe::readHeader(int& width, int& height)
{
	int depth = 0;
	width = height = 0;
	std::string line;
	for (int n = 0; n < 16; n++)
	{
		line.clear();
		for (int c; (c = next()) != '\n'; )
		{
			if (c < 0 || line.size() > 64)
				return false;
			line += (char)c;
		}

		if (n == 0 && line != "P7")
			return false;
		else if (line == "ENDHDR")
			return width > 0 && height > 0 && width <= 4096 && height <= 4096 && depth == 4;
		else if (line.compare(0, 6, "WIDTH ") == 0)
			width = atoi(line.c_str() + 6);
		else if (line.compare(0, 7, "HEIGHT ") == 0)
			height = atoi(line.c_str() + 7);
		else if (line.compare(0, 6, "DEPTH ") == 0)
			depth = atoi(line.c_str() + 6);
	}
	return false;
}
