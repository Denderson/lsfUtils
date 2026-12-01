Shader "Futile/CustomStardust"
{
    Properties
    {
        _MainTex ("Texture", 2D) = "white" {}
    }
    SubShader
    {
        Tags { "Queue"="Transparent" "IgnoreProjector"="True" "RenderType"="Transparent" }
        Blend SrcAlpha One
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
                float4 color : COLOR;
                float2 uv : TEXCOORD0;
            };

            struct v2f
            {
                float4 vertex : SV_POSITION;
                float4 color : COLOR;
                float2 uv : TEXCOORD0;
            };

            sampler2D _MainTex;
            float4 _StardustColor1; // ading some stardust color variations :)
            float4 _StardustColor2;

            v2f vert (appdata v)
            {
                v2f o;
                o.vertex = UnityObjectToClipPos(v.vertex);
                o.uv = v.uv;
                o.color = v.color;
                return o;
            }

            fixed4 frag (v2f i) : SV_Target
            {
                float2 centered_uv = i.uv - 0.5;
                float dist = length(centered_uv);
                float angle = atan2(centered_uv.y, centered_uv.x);

                float particleSeed = frac(sin(dot(i.color.rgb, float3(12.9898, 78.233, 45.5432))) * 43758.5453);
                float t = _Time.y * 1.4 + (particleSeed * 6.2831);

                float circleMorph = sin(angle * 3.0 + t * 0.4) * 0.025 
                                  + cos(angle * 5.0 - t * 0.3) * 0.015 
                                  + sin(angle * 2.0 + particleSeed * 10.0) * 0.012;
                float morphDist = dist + circleMorph;

                float coreMask = 1.0 - smoothstep(0.08, 0.17, morphDist);

                float swirl1 = sin(morphDist * 32.0 - angle * 4.0 + t * 1.8);
                float swirl2 = cos(morphDist * 22.0 + angle * 5.0 - t * 1.2);
                float internalStardust = (swirl1 * swirl2) * 0.5 + 0.5;
                float core = coreMask * (internalStardust * 0.4 + 0.6);

                float rayCount = 6.0 + floor(particleSeed * 6.0);
                float ray1 = sin(angle * rayCount + t * 2.2) * 0.5 + 0.5;
                float ray2 = cos(angle * (rayCount * 0.7) - t * 1.6) * 0.5 + 0.5;
                float spikes = smoothstep(0.2, 0.8, ray1 * ray2);
                
                float rayMask = smoothstep(0.06, 0.17, morphDist) * (1.0 - smoothstep(0.17, 0.34, morphDist));
                float corona = spikes * rayMask * 1.1;

                float ambientGlow = 0.018 / (morphDist * morphDist + 0.006);
                ambientGlow *= smoothstep(0.45, 0.05, morphDist);

                float colorWave = sin(t * 1.1 + angle * 2.0 + particleSeed * 3.14) * 0.5 + 0.5;
                float colorMixRatio = lerp(0.3, 0.7, colorWave);
                // im too fuckin lazy to switch the names sorry
                float3 brightGreen = _StardustColor1.rgb;
                float3 goldenYellow = _StardustColor2.rgb;

                float3 dynamicBlend = lerp(brightGreen, goldenYellow, colorMixRatio);
                float3 particleBaseTint = i.color.rgb;

                float3 coreColor = dynamicBlend * particleBaseTint * core * 1.5;
                float3 coronaColor = dynamicBlend * corona * 1.3;
                float3 ambientColor = dynamicBlend * ambientGlow * 0.4;

                float3 combinedRGB = coreColor + coronaColor + ambientColor;
                
                float maxChannel = max(combinedRGB.r, max(combinedRGB.g, combinedRGB.b));
                if (maxChannel > 1.0)
                {
                    combinedRGB /= maxChannel; 
                }

                float totalAlpha = (core * 1.5) + corona + (ambientGlow * 0.5);

                fixed4 finalColor;
                finalColor.rgb = combinedRGB;
                finalColor.a = clamp(totalAlpha * i.color.a, 0.0, 1.0);

                return finalColor;
            }
            ENDCG
        }
    }
}