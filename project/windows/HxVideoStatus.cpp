#include <cstdint>

/*
 * Windows Media Foundation backend integration point.
 *
 * IMFSourceReader, audio output, D3D texture transport
 * and Haxe/Lime bindings are not implemented.
 */

extern "C" {

__declspec(dllexport)
const char* hxvideo_backend_name() {
    return "Windows Media Foundation (not implemented)";
}

__declspec(dllexport)
int hxvideo_is_available() {
    return 0;
}

}
