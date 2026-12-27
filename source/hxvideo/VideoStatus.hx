package hxvideo;

enum VideoStatus
{
    Idle;
    Loading;
    Ready;
    Playing;
    Paused;
    Stopped;
    Completed;
    Error(message:String);
}
