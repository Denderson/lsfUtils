Shader "Futile/ThreadSpiral"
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

			half4 frag (v2f i) : SV_Target
			{
				float LINE_WIDTH        = 0.015;
				float LINE_SPACING      = 0.03;
				float GLOW_RANGE        = 0.05;
				float GLOW_SHARPNESS    = 2.5;

				half3 LINE_COLOR        = half3(0.373, 0.11, 0.831);
				half3 GLOW_COLOR        = half3(1.0, 0.73, 0.368);
				half3 BASE_GLOW_COLOR   = half3(0.355, 0.31, 0.87);

				float PULSE_LENGTH      = 0.9;
				float PULSE_WIDTH       = 0.15;
				float PULSE_SPEED       = 0.05;

				float BASE_GLOW_RANGE     = 0.075;
				float BASE_GLOW_SHARPNESS = 1.7;
				float BASE_GLOW_SPEED     = 0.4;

				float TWO_PI = 6.2832;
				float FADE_START = 0.3;
				float FADE_RANGE = 2.5;

				float2 uv = i.uv - 0.5;

				float r = length(uv);
				float theta = atan2(uv.y, uv.x);

				float n = floor((r - LINE_SPACING * theta) / (TWO_PI * LINE_SPACING) + 0.5);
				float armPos = theta + TWO_PI * n;
				float dist = abs(r - LINE_SPACING*armPos);

				float s = 0.5 * LINE_SPACING * armPos * armPos;

				float aa = 0.004;
				float lineMask = 1.0 - smoothstep(LINE_WIDTH, LINE_WIDTH + aa, dist);

				float fadeStart = FADE_START * TWO_PI;
				float fadeFactor = 1.0 - smoothstep(fadeStart, fadeStart + FADE_RANGE, s);
				lineMask *= fadeFactor;

				float phaseRaw = s - _Time.y * PULSE_SPEED + PULSE_LENGTH * 0.5;
				float phaseMod = fmod(phaseRaw, PULSE_LENGTH);
				if (phaseMod < 0.0) phaseMod += PULSE_LENGTH;
				float phase = phaseMod - PULSE_LENGTH * 0.5;
				float pulse = 1.0 - smoothstep(0.0, PULSE_WIDTH * 0.5, abs(phase));

				float glowMask = pow(1.0 - smoothstep(0.0, GLOW_RANGE, dist), GLOW_SHARPNESS);
				float glow = glowMask * pulse * fadeFactor;

				float baseGlowMask = pow(1.0 - smoothstep(0.0, BASE_GLOW_RANGE, dist), BASE_GLOW_SHARPNESS);
				float baseBreath = 0.5 + 0.5 * sin(_Time.y * BASE_GLOW_SPEED);
				float baseGlow = baseGlowMask * baseBreath * fadeFactor;

				half3 col = half3(0.0, 0.0, 0.0);
				col = lerp(col, BASE_GLOW_COLOR, baseGlow);
				col = lerp(col, LINE_COLOR, lineMask);
				col = lerp(col, GLOW_COLOR, glow);

				float alpha = saturate(lineMask + glow + baseGlow) * i.clr.a;

				return half4(col, alpha);
			}
			ENDCG
		}
	}
}