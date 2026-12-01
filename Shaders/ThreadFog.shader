Shader "Futile/ThreadFog"
{
	SubShader
	{
		Tags
		{
			"Queue" = "Transparent"
			"IgnoreProjector" = "True"
			"RenderType" = "Transparent"
		}

		ZWrite Off
		Blend SrcAlpha OneMinusSrcAlpha
		Cull Off

		Pass
		{
			CGPROGRAM
			#pragma target 3.0
			#pragma vertex vert
			#pragma fragment frag
			#include "UnityCG.cginc"

			sampler2D _MainTex;
			float4 _MainTex_ST;

			struct v2f {
				float4 pos : SV_POSITION;
				float2 uv  : TEXCOORD0;
				float4 clr : COLOR;
			};

			v2f vert (appdata_full v)
			{
				v2f o;
				o.pos = UnityObjectToClipPos(v.vertex);
				o.uv = TRANSFORM_TEX(v.texcoord, _MainTex);
				o.clr = v.color;
				return o;
			}

			float hash21(float2 p)
			{
				p = frac(p * float2(12.345, 54.321));
				p += dot(p, p + 12.34);
				return frac(p.x * p.y);
			}

			float valueNoise(float2 p)
			{
				float2 i = floor(p);
				float2 f = frac(p);

				float a = hash21(i);
				float b = hash21(i + float2(1.0, 0.0));
				float c = hash21(i + float2(0.0, 1.0));
				float d = hash21(i + float2(1.0, 1.0));

				float2 u = f * f * (3.0 - 2.0 * f);

				return lerp(lerp(a, b, u.x), lerp(c, d, u.x), u.y);
			}

			float fbm(float2 p)
			{
				float2x2 PER_LAYER_ROTATION = float2x2(0.8, 0.6, -0.6, 0.8);
				float STARTING_STRENGTH = 0.5;
				float STRENGTH_MULTIPLIER = 0.5;

				float sum = 0.0;
				float str = STARTING_STRENGTH;

				for (int i = 0; i < 5; i++)
				{
					sum += str * valueNoise(p);
					p = mul(PER_LAYER_ROTATION, p) * 2.0;
					str *= STRENGTH_MULTIPLIER;
				}
				return sum;
			}

			half4 frag (v2f i) : SV_Target
			{
				float NOISE_CELL_SIZE = 12.0;
				float NOISE_SPEED     = 0.09;

				half3 DARK_COLOUR  = half3(0.369, 0.078, 0.588);
				half3 LIGHT_COLOUR = half3(0.161, 0.004, 0.286);

				float2 uv = i.uv;
				float n = fbm(uv * NOISE_CELL_SIZE + _Time.y * NOISE_SPEED);
				half3 col = lerp(DARK_COLOUR, LIGHT_COLOUR, n);

				float alpha = 0.2 * i.clr.a;

				return half4(col, alpha);
			}
			ENDCG
		}
	}
}
