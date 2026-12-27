package com.saxengine.hxvideo;

/**
 * Android native backend integration point.
 *
 * MediaExtractor, MediaCodec, AudioTrack, JNI and
 * OpenGL SurfaceTexture integration are not implemented.
 */
public final class HxVideoStatus {
    private HxVideoStatus() {}

    public static String getBackendName() {
        return "Android MediaCodec (not implemented)";
    }

    public static boolean isAvailable() {
        return false;
    }
}
