#pragma once
#ifndef ES_CORE_COMPONENTS_VIDEO_PIPE_H
#define ES_CORE_COMPONENTS_VIDEO_PIPE_H

#include <atomic>
#include <string>
#include <thread>
#include <vector>
#include <sys/types.h>

struct VideoContext;

// goodluckOS has no VLC: the app's ffmpeg decodes the clip into RGBA frames (PAM images on a pipe), read on a thread
// into the context's two surfaces as VLC's callbacks would
class VideoPipe
{
public:
	VideoPipe(VideoContext* context, const std::string& path, int maxWidth, int maxHeight);
	~VideoPipe();

	int frames() const { return mFrames; }
	bool ended() const { return mEnded; }
	int width() const { return mWidth; }
	int height() const { return mHeight; }

	// ES waits for all of its children after a game, so no ffmpeg may run then
	static void stopAll();

private:
	void run();
	int next();
	bool readFully(unsigned char* to, size_t size);
	bool readHeader(int& width, int& height);
	void kill();

	VideoContext* mContext;
	pid_t mPid;
	int mFd;
	std::vector<unsigned char> mBuffer;
	size_t mPos, mLen;
	std::thread mThread;
	std::atomic<int> mFrames, mWidth, mHeight;
	std::atomic<bool> mEnded;
};

#endif // ES_CORE_COMPONENTS_VIDEO_PIPE_H
