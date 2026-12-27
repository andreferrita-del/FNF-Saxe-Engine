package hxvideo;

/**
 * Metadata for a decoded video frame.
 *
 * Pixel storage and GPU texture transport still require
 * a platform-specific implementation.
 */
typedef VideoFrame =
{
    var width:Int;
    var height:Int;
    var timestamp:Float;
    var pixelFormat:String;
}
