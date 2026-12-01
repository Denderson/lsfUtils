Shader "Utility/WaveLightOverlay"
{
    Properties { _MainTex ("Texture", 2D) = "white" {} }
    SubShader
    {
        Blend One One
        ZWrite Off
        Cull Off

        Pass
        {
            CGPROGRAM
            #pragma vertex vert
            #pragma fragment frag
            #include "UnityCG.cginc"

            struct appdata
            {
                float4 vertex : POSITION;
                float2 uv : TEXCOORD0;
            };

            struct v2f
            {
                float4 pos : SV_POSITION;
                float2 uv : TEXCOORD0;
            };

            float2 _SourcePosPixels;
            float _MinWidth;
            float _MaxWidth;
            float _Height;

            float _FadeRadius;
            float _WaveSpeed;
            float _WaveFreq;
            float _WaveSharpness;
            float _BaseIntensity;

            float _TimeOffset;
            float2 _LightmapSize;
            float _EdgeSoftness;

            v2f vert (appdata v)
            {
                v2f o;
                o.pos = UnityObjectToClipPos(v.vertex);
                o.uv = v.uv;
                return o;
            }

            float TrapezoidMask(float2 localPos)
            {
                float verticalMask = 1.0 - smoothstep(_Height * 0.5 - _EdgeSoftness, _Height * 0.5, abs(localPos.y));

                float verticalFraction = saturate((localPos.y + _Height * 0.5) / max(_Height, 0.0001));
                float widthHere = lerp(_MaxWidth, _MinWidth, verticalFraction);

                float horizontalMask = 1.0 - smoothstep(widthHere * 0.5 - _EdgeSoftness, widthHere * 0.5, abs(localPos.x));

                return verticalMask * horizontalMask;
            }

            float RippleIntensity(float distanceFromSource)
            {
                float envelope = 1.0 - smoothstep(0.0, _FadeRadius, distanceFromSource);
                envelope *= envelope;

                float wave = sin(distanceFromSource * _WaveFreq * 6.2831 - _TimeOffset * (_WaveSpeed * _WaveFreq * 6.2831));
                wave = 0.5 + 0.5 * wave;
                wave = lerp(1.0 - _WaveSharpness, 1.0, wave);

                float core = 1.0 - smoothstep(0.0, _FadeRadius * 0.25, distanceFromSource);

                float intensity = envelope * wave * _BaseIntensity;
                return max(intensity, core * envelope * 0.9);
            }

            fixed frag (v2f i) : SV_Target
            {
                float2 pixelPos = i.uv * _LightmapSize;
                float2 localPos = pixelPos - _SourcePosPixels;

                float shapeMask = TrapezoidMask(localPos);
                if (shapeMask <= 0.0) return 0.0;

                float distanceFromSource = length(localPos);
                float rippleValue = RippleIntensity(distanceFromSource);

                return saturate(rippleValue * shapeMask);
            }
            ENDCG
        }
    }
}