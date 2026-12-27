package com.saxengine.hxvideo;

import android.media.MediaCodec;
import android.media.MediaExtractor;
import android.media.MediaFormat;
import android.media.MediaPlayer;
import android.media.Image;
import android.graphics.Rect;
import android.util.Base64;

import java.io.IOException;
import java.nio.ByteBuffer;
import java.util.Locale;

public final class HxVideoPlayer {

    private static final int IDLE = 0;
    private static final int LOADING = 1;
    private static final int READY = 2;
    private static final int PLAYING = 3;
    private static final int PAUSED = 4;
    private static final int STOPPED = 5;
    private static final int COMPLETED = 6;
    private static final int ERROR = 7;

    private static final int MAX_FRAME_WIDTH = 480;

    private static MediaExtractor extractor;
    private static MediaCodec decoder;
    private static MediaPlayer audioPlayer;

    private static MediaCodec.BufferInfo bufferInfo;

    private static int status = IDLE;

    private static int videoWidth;
    private static int videoHeight;
    private static int frameRate;

    private static long durationMs;
    private static long startNanoTime;

    private static boolean hasAudio;
    private static boolean inputEos;
    private static boolean outputEos;

    private static float volume = 1.0f;

    private static int sequence;
    private static String lastError = "";

    private static String pendingFrame;
    private static double pendingTimestamp;

    private HxVideoPlayer() {
    }

    public static synchronized boolean isAvailable() {
        return android.os.Build.VERSION.SDK_INT >= 21;
    }

    public static synchronized boolean open(String path) {
        releaseResources();

        status = LOADING;
        lastError = "";
        sequence = 0;
        pendingFrame = null;
        pendingTimestamp = 0;
        inputEos = false;
        outputEos = false;

        try {
            if (path == null || path.length() == 0) {
                throw new IllegalArgumentException("Empty video path.");
            }

            extractor = new MediaExtractor();
            extractor.setDataSource(path);

            int videoTrack = -1;
            int audioTrack = -1;

            MediaFormat videoFormat = null;

            for (int i = 0; i < extractor.getTrackCount(); i++) {
                MediaFormat format = extractor.getTrackFormat(i);

                String mime = format.getString(MediaFormat.KEY_MIME);

                if (mime == null) {
                    continue;
                }

                if (mime.startsWith("video/") && videoTrack < 0) {
                    videoTrack = i;
                    videoFormat = format;
                }

                if (mime.startsWith("audio/") && audioTrack < 0) {
                    audioTrack = i;
                }
            }

            if (videoTrack < 0 || videoFormat == null) {
                throw new IOException("No supported video track.");
            }

            extractor.selectTrack(videoTrack);

            videoWidth = videoFormat.getInteger(MediaFormat.KEY_WIDTH);
            videoHeight = videoFormat.getInteger(MediaFormat.KEY_HEIGHT);

            if (videoFormat.containsKey(MediaFormat.KEY_FRAME_RATE)) {
                frameRate = videoFormat.getInteger(MediaFormat.KEY_FRAME_RATE);
            } else {
                frameRate = 30;
            }

            if (videoFormat.containsKey(MediaFormat.KEY_DURATION)) {
                durationMs = videoFormat.getLong(MediaFormat.KEY_DURATION) / 1000L;
            } else {
                durationMs = 0;
            }

            hasAudio = audioTrack >= 0;

            String mime = videoFormat.getString(MediaFormat.KEY_MIME);

            decoder = MediaCodec.createDecoderByType(mime);
            decoder.configure(videoFormat, null, null, 0);
            decoder.start();

            bufferInfo = new MediaCodec.BufferInfo();

            if (hasAudio) {
                audioPlayer = new MediaPlayer();
                audioPlayer.setDataSource(path);
                audioPlayer.setVolume(volume, volume);

                audioPlayer.setOnCompletionListener(
                    new MediaPlayer.OnCompletionListener() {
                        @Override
                        public void onCompletion(MediaPlayer player) {
                            synchronized (HxVideoPlayer.class) {
                                if (status == PLAYING && outputEos) {
                                    status = COMPLETED;
                                }
                            }
                        }
                    }
                );

                audioPlayer.prepare();
            }

            status = READY;
            return true;

        } catch (Throwable error) {
            lastError = error.toString();
            status = ERROR;
            releaseResources();
            return false;
        }
    }

    public static synchronized boolean play() {
        if (status != READY && status != PAUSED) {
            return false;
        }

        try {
            if (audioPlayer != null && !audioPlayer.isPlaying()) {
                audioPlayer.start();
            }

            startNanoTime = System.nanoTime();
            status = PLAYING;
            return true;

        } catch (Throwable error) {
            lastError = error.toString();
            status = ERROR;
            return false;
        }
    }

    public static synchronized void pause() {
        if (status != PLAYING) {
            return;
        }

        try {
            if (audioPlayer != null && audioPlayer.isPlaying()) {
                audioPlayer.pause();
            }

            status = PAUSED;

        } catch (Throwable error) {
            lastError = error.toString();
            status = ERROR;
        }
    }

    public static synchronized void stop() {
        releaseResources();
        status = STOPPED;
    }

    public static synchronized boolean seek(double milliseconds) {
        if (extractor == null || decoder == null) {
            return false;
        }

        try {
            long positionUs = Math.max(0L, (long) (milliseconds * 1000.0));

            extractor.seekTo(
                positionUs,
                MediaExtractor.SEEK_TO_PREVIOUS_SYNC
            );

            decoder.flush();

            inputEos = false;
            outputEos = false;
            pendingFrame = null;
            pendingTimestamp = 0;

            if (audioPlayer != null) {
                audioPlayer.seekTo((int) Math.max(0, milliseconds));
            }

            startNanoTime = System.nanoTime();

            if (status == COMPLETED || status == STOPPED) {
                status = PAUSED;
            }

            return true;

        } catch (Throwable error) {
            lastError = error.toString();
            return false;
        }
    }

    public static synchronized void setVolume(double value) {
        volume = (float) Math.max(0.0, Math.min(1.0, value));

        if (audioPlayer != null) {
            audioPlayer.setVolume(volume, volume);
        }
    }

    public static synchronized double getVolume() {
        return volume;
    }

    public static synchronized double getPosition() {
        if (audioPlayer != null) {
            try {
                return audioPlayer.getCurrentPosition();
            } catch (Throwable ignored) {
            }
        }

        if (status == PLAYING) {
            return (System.nanoTime() - startNanoTime) / 1000000.0;
        }

        return 0;
    }

    public static synchronized double getDuration() {
        return durationMs;
    }

    public static synchronized int getStatus() {
        return status;
    }

    public static synchronized String getLastError() {
        return lastError;
    }

    public static synchronized String getInfo() {
        return String.format(
            Locale.US,
            "{\"width\":%d,\"height\":%d,\"duration\":%d,"
                + "\"frameRate\":%d,\"hasAudio\":%s,\"hasVideo\":true}",
            videoWidth,
            videoHeight,
            durationMs,
            frameRate,
            hasAudio ? "true" : "false"
        );
    }

    /*
     * Called once per game update.
     * Returns one synchronized RGBA frame or null.
     *
     * Format:
     * width|height|timestampMs|sequence|base64RGBA
     */
    public static synchronized String updateFrame() {
        if (status != PLAYING || decoder == null) {
            return null;
        }

        try {
            double clock = getPosition();

            if (pendingFrame != null) {
                if (pendingTimestamp <= clock + 12.0) {
                    String ready = pendingFrame;
                    pendingFrame = null;
                    return ready;
                }

                return null;
            }

            String frame = decodeNextFrame();

            if (frame == null) {
                if (outputEos && pendingFrame == null) {
                    if (audioPlayer == null || !audioPlayer.isPlaying()) {
                        status = COMPLETED;
                    }
                }

                return null;
            }

            double timestamp = extractTimestamp(frame);

            if (timestamp <= clock + 12.0) {
                return frame;
            }

            pendingFrame = frame;
            pendingTimestamp = timestamp;

            return null;

        } catch (Throwable error) {
            lastError = error.toString();
            status = ERROR;
            return null;
        }
    }

    private static double extractTimestamp(String frame) {
        try {
            int first = frame.indexOf('|');
            int second = frame.indexOf('|', first + 1);
            int third = frame.indexOf('|', second + 1);

            return Double.parseDouble(
                frame.substring(second + 1, third)
            );

        } catch (Throwable ignored) {
            return 0;
        }
    }

    private static String decodeNextFrame() throws Exception {
        if (decoder == null || extractor == null) {
            return null;
        }

        for (int attempt = 0; attempt < 8; attempt++) {

            if (!inputEos) {
                int inputIndex = decoder.dequeueInputBuffer(0);

                if (inputIndex >= 0) {
                    ByteBuffer input = decoder.getInputBuffer(inputIndex);

                    if (input == null) {
                        decoder.queueInputBuffer(
                            inputIndex,
                            0,
                            0,
                            0,
                            0
                        );
                    } else {
                        input.clear();

                        int sampleSize = extractor.readSampleData(input, 0);

                        if (sampleSize < 0) {
                            decoder.queueInputBuffer(
                                inputIndex,
                                0,
                                0,
                                0,
                                MediaCodec.BUFFER_FLAG_END_OF_STREAM
                            );

                            inputEos = true;

                        } else {
                            long presentationTime = extractor.getSampleTime();

                            decoder.queueInputBuffer(
                                inputIndex,
                                0,
                                sampleSize,
                                presentationTime,
                                0
                            );

                            extractor.advance();
                        }
                    }
                }
            }

            int outputIndex = decoder.dequeueOutputBuffer(bufferInfo, 0);

            if (outputIndex == MediaCodec.INFO_TRY_AGAIN_LATER) {
                continue;
            }

            if (outputIndex == MediaCodec.INFO_OUTPUT_FORMAT_CHANGED) {
                continue;
            }

            if (outputIndex < 0) {
                continue;
            }

            boolean eos =
                (bufferInfo.flags & MediaCodec.BUFFER_FLAG_END_OF_STREAM) != 0;

            String result = null;

            if (bufferInfo.size > 0) {
                Image image = decoder.getOutputImage(outputIndex);

                if (image != null) {
                    try {
                        result = convertImage(
                            image,
                            bufferInfo.presentationTimeUs / 1000.0,
                            sequence++
                        );
                    } finally {
                        image.close();
                    }
                }
            }

            decoder.releaseOutputBuffer(outputIndex, false);

            if (eos) {
                outputEos = true;
            }

            if (result != null) {
                return result;
            }

            if (outputEos) {
                return null;
            }
        }

        return null;
    }

    private static String convertImage(
        Image image,
        double timestamp,
        int frameSequence
    ) {
        Image.Plane[] planes = image.getPlanes();

        if (planes == null || planes.length < 3) {
            return null;
        }

        Rect crop = image.getCropRect();

        int sourceWidth = crop.width();
        int sourceHeight = crop.height();

        if (sourceWidth <= 0 || sourceHeight <= 0) {
            return null;
        }

        float scale = Math.min(
            1.0f,
            MAX_FRAME_WIDTH / (float) sourceWidth
        );

        int outputWidth = Math.max(
            1,
            Math.round(sourceWidth * scale)
        );

        int outputHeight = Math.max(
            1,
            Math.round(sourceHeight * scale)
        );

        ByteBuffer yBuffer = planes[0].getBuffer();
        ByteBuffer uBuffer = planes[1].getBuffer();
        ByteBuffer vBuffer = planes[2].getBuffer();

        int yRowStride = planes[0].getRowStride();
        int yPixelStride = planes[0].getPixelStride();

        int uRowStride = planes[1].getRowStride();
        int uPixelStride = planes[1].getPixelStride();

        int vRowStride = planes[2].getRowStride();
        int vPixelStride = planes[2].getPixelStride();

        byte[] rgba = new byte[outputWidth * outputHeight * 4];

        int outputOffset = 0;

        for (int y = 0; y < outputHeight; y++) {
            int sourceY = crop.top + Math.min(
                sourceHeight - 1,
                (int) (y / scale)
            );

            for (int x = 0; x < outputWidth; x++) {
                int sourceX = crop.left + Math.min(
                    sourceWidth - 1,
                    (int) (x / scale)
                );

                int yIndex =
                    yBuffer.position()
                    + sourceY * yRowStride
                    + sourceX * yPixelStride;

                int chromaX = sourceX >> 1;
                int chromaY = sourceY >> 1;

                int uIndex =
                    uBuffer.position()
                    + chromaY * uRowStride
                    + chromaX * uPixelStride;

                int vIndex =
                    vBuffer.position()
                    + chromaY * vRowStride
                    + chromaX * vPixelStride;

                int yy = yBuffer.get(yIndex) & 0xff;
                int uu = (uBuffer.get(uIndex) & 0xff) - 128;
                int vv = (vBuffer.get(vIndex) & 0xff) - 128;

                int c = Math.max(0, yy - 16);

                int r = (298 * c + 409 * vv + 128) >> 8;
                int g = (298 * c - 100 * uu - 208 * vv + 128) >> 8;
                int b = (298 * c + 516 * uu + 128) >> 8;

                rgba[outputOffset++] = (byte) 255;
                rgba[outputOffset++] = (byte) clamp(r);
                rgba[outputOffset++] = (byte) clamp(g);
                rgba[outputOffset++] = (byte) clamp(b);
            }
        }

        String encoded = Base64.encodeToString(
            rgba,
            Base64.NO_WRAP
        );

        return outputWidth
            + "|" + outputHeight
            + "|" + timestamp
            + "|" + frameSequence
            + "|" + encoded;
    }

    private static int clamp(int value) {
        return Math.max(0, Math.min(255, value));
    }

    private static void releaseResources() {
        if (audioPlayer != null) {
            try {
                audioPlayer.setOnCompletionListener(null);
                audioPlayer.stop();
            } catch (Throwable ignored) {
            }

            try {
                audioPlayer.release();
            } catch (Throwable ignored) {
            }

            audioPlayer = null;
        }

        if (decoder != null) {
            try {
                decoder.stop();
            } catch (Throwable ignored) {
            }

            try {
                decoder.release();
            } catch (Throwable ignored) {
            }

            decoder = null;
        }

        if (extractor != null) {
            try {
                extractor.release();
            } catch (Throwable ignored) {
            }

            extractor = null;
        }

        bufferInfo = null;
        pendingFrame = null;
        pendingTimestamp = 0;
        inputEos = false;
        outputEos = false;
        hasAudio = false;
    }
}
