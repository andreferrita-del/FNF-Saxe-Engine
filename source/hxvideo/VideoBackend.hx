package hxvideo;

interface VideoBackend
{
    public function open(path:String):Bool;
    public function play():Bool;
    public function pause():Void;
    public function stop():Void;
    public function seek(position:Float):Bool;

    public function setVolume(volume:Float):Void;
    public function getVolume():Float;

    public function getPosition():Float;
    public function getDuration():Float;
    public function getStatus():VideoStatus;
    public function getInfo():Null<VideoInfo>;

    public function readFrame():Null<VideoFrame>;

    public function update():Void;
    public function dispose():Void;
}
