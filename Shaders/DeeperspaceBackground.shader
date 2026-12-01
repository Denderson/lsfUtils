Shader "Futile/DeeperspaceBackground"
{
    Properties
    {
        _MainTex  ("Texture", 2D) = "white" {}
        _Intensity ("Intensity", Range(0, 1)) = 0.7
        _WaveDir  ("Wave Direction", Vector) = (0, 1, 0, 0)
    }
    SubShader
    {
        Tags { "Queue" = "Transparent" "IgnoreProjector" = "False" "RenderType" = "Transparent" }
        Blend SrcAlpha OneMinusSrcAlpha
        ZWrite Off
        Cull Off
        GrabPass {}
        Pass
        {
            CGPROGRAM
            #pragma target 4.0
            #pragma vertex vert
            #pragma fragment frag
            #include "UnityCG.cginc"
            #include "_ShaderFix.cginc"
            #include "_Functions.cginc"

            struct appdata
            {
                float4 vertex : POSITION;
                float2 uv     : TEXCOORD0;
            };

            struct v2f
            {
                float4 pos    : SV_POSITION;
                float2 uv     : TEXCOORD0;
                float2 scrPos : TEXCOORD1;
                float4 clr    : COLOR;
            };

            sampler2D _GrabTexture;
            float4    _MainTex_ST;
            uniform float  _RAIN;
            uniform float2 _screenSize;
            float  _Intensity;
            float2 _WaveDir;

            float Hash(float2 p)
            {
                return frac(sin(dot(p, float2(127.1, 311.7))) * 43758.5453123);
            }

            float Noise2D(float2 p)
            {
                float2 i = floor(p);
                float2 f = frac(p);
                float a = Hash(i);
                float b = Hash(i + float2(1.0, 0.0));
                float c = Hash(i + float2(0.0, 1.0));
                float d = Hash(i + float2(1.0, 1.0));
                float2 u = f * f * (3.0 - 2.0 * f);
                return lerp(lerp(a, b, u.x), lerp(c, d, u.x), u.y);
            }

            float WaveField(float2 uv, float t, float2 dir)
            {
                float f = 0.0;
                for (int i = 1; i < 4; i++)
                {
                    float2 p      = uv * (float)i * 0.9;
                    float  n1     = Noise2D(p);
                    float  n2     = Noise2D(p * 1.3);
                    float  phase  = t * 0.15;
                    float  travel = dot(p, dir);
                    f += sin(travel + phase + n1);
                    f += cos(travel * 0.8 + phase + n2);
                }
                return f;
            }

            float EnergyField(float2 uv, float t, float2 dir)
            {
                float e = 0.0;
                for (int i = 1; i < 3; i++)
                {
                    float2 p      = uv * (float)i * 0.9;
                    float  travel = dot(p, dir);
                    float  w      = sin(travel + t * 0.15) + cos(travel * 0.8 + t * 0.15);
                    e += 1.0 / max(abs(w) + 0.25, 0.001);
                }
                return e;
            }

            v2f vert(appdata_full v)
            {
                v2f o;
                o.pos    = UnityObjectToClipPos(v.vertex);
                o.uv     = TRANSFORM_TEX(v.texcoord, _MainTex);
                o.scrPos = ComputeScreenPos(o.pos).xy;
                o.clr    = v.color;
                return o;
            }

            fixed4 frag(v2f i) : SV_Target
            {
                float2 snapped;
                snapped.x = (floor(i.scrPos.x * _screenSize.x) + 0.5) / _screenSize.x;
                snapped.y = (floor(i.scrPos.y * _screenSize.y) + 0.5) / _screenSize.y;

                fixed4 grab = tex2D(_GrabTexture, snapped);

                float t = min(_RAIN * 40.0, 10000.0);

                float2 dir = normalize(length(_WaveDir) < 0.0001 ? float2(0, 1) : _WaveDir);

                float f = WaveField(i.scrPos * 2.2, t, dir);
                float e = EnergyField(i.scrPos * 2.0, t, dir);
                e = smoothstep(0.6, 2.0, clamp(e, 0.0, 4.0));

                float wave      = sin(f);
                float aw        = abs(wave);
                float lineMask  = smoothstep(0.45, 0.5, aw) - smoothstep(0.5, 0.55, aw);
                float core      = exp(-8.0 * aw);
                float thickness = clamp(lerp(1.5, 4.0, e), 1.0, 4.0);
                core = pow(max(core, 0.0001), 1.0 / thickness);

                float mask = core * lineMask * _Intensity * i.clr.a;

                // Will likely use different ripple colors later on
                #ifdef RIPPLE
                    fixed3 waveCol = lerp(_RippleGold.xyz, _RippleColor.xyz, e * 0.4);
                #else
                    fixed3 waveCol = lerp(fixed3(1.0, 0.78, 0.35), fixed3(0.6, 0.4, 1.0), e * 0.4);
                #endif

                // Not using pure black since that would not render properly in futile
                fixed3 col = grab.rgb + mask * waveCol;
                col = clamp(col, 0.004, 1.0);

                return fixed4(col, mask);
            }
            ENDCG
        }
    }
}
