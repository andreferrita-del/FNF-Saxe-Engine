package shaders;

import flixel.system.FlxAssets.FlxShader;

class VerticalWaveShader extends FlxShader
{
    @:glFragmentSource("
        #pragma header

        uniform float uTime;
        uniform float uSpeed;
        uniform float uFrequency;
        uniform float uWaveAmplitude;

        vec2 sineWave(vec2 pt)
        {
            float offsetX = sin(
                pt.y * uFrequency + uTime * uSpeed
            ) * uWaveAmplitude;

            pt.x += offsetX;

            return pt;
        }

        void main()
        {
            vec2 uv = sineWave(openfl_TextureCoordv);

            gl_FragColor = texture2D(bitmap, uv);
        }
    ")

    public function new()
    {
        super();

        uTime.value = [0.0];
        uSpeed.value = [0.3];
        uFrequency.value = [5.0];
        uWaveAmplitude.value = [0.02];
    }

    public function updateShader(elapsed:Float):Void
    {
        uTime.value[0] += elapsed;
    }

    public function setSpeed(value:Float):Void
    {
        uSpeed.value = [value];
    }

    public function setFrequency(value:Float):Void
    {
        uFrequency.value = [value];
    }

    public function setWaveAmplitude(value:Float):Void
    {
        uWaveAmplitude.value = [value];
    }
}
