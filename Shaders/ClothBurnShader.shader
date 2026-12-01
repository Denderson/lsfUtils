Shader "Futile/ClothBurnShader"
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
            #pragma vertex vert
            #pragma fragment frag
            #include "UnityCG.cginc"

            struct appdata_t
            {
                float4 vertex : POSITION;
                float2 texcoord : TEXCOORD0;
                float4 color : COLOR;
            };

            struct v2f
            {
                float4 vertex : SV_POSITION;
                float2 texcoord : TEXCOORD0;
                float4 color : COLOR;
            };

            v2f vert(appdata_t v)
            {
                v2f o;
                o.vertex = UnityObjectToClipPos(v.vertex);
                o.texcoord = v.texcoord;
                o.color = v.color;
                return o;
            }

            float hash(float2 p)
            {
                return frac(sin(dot(p, float2(12.9898, 78.233))) * 43758.5453);
            }

            float valueNoise(float2 p)
            {
                float2 i = floor(p);
                float2 f = frac(p);
                f = f * f * (3.0 - 2.0 * f); 
                
                float a = hash(i);
                float b = hash(i + float2(1.0, 0.0));
                float c = hash(i + float2(0.0, 1.0));
                float d = hash(i + float2(1.0, 1.0));
                
                return lerp(lerp(a, b, f.x), lerp(c, d, f.x), f.y);
            }

            fixed4 frag(v2f i) : SV_Target
            {
                float weaveScaleX = 150.0;
                float weaveScaleY = 150.0;
                float burnYStart = 0.4;
                float burnYEnd = 0.95;
                float4 emberColor1 = float4(0.9, 0.1, 0.0, 1.0);
                float4 emberColor2 = float4(1.0, 0.7, 0.1, 1.0);

                float threadX = abs(sin(i.texcoord.x * weaveScaleX));
                float threadY = abs(sin(i.texcoord.y * weaveScaleY));
                float weavePattern = (threadX * threadY) * 0.3 + 0.7;

                float fabricWear = valueNoise(i.texcoord * 30.0);
                weavePattern *= lerp(0.8, 1.0, fabricWear);

                float yPos = 1.0 - i.texcoord.y;

                float burnGradient = smoothstep(burnYStart, burnYEnd, yPos);
                float charGradient = smoothstep(burnYStart - 0.15, burnYEnd - 0.05, yPos);

                float time = _Time.y;
                
                float n1 = valueNoise(i.texcoord * 25.0 - float2(0, time * 0.4));
                float n2 = valueNoise(i.texcoord * 40.0 + float2(time * 0.3, 0));
                float fireNoise = n1 * n2 * 2.0; 

                float pulse = sin(time * 5.0) * 0.5 + 0.5; 
                float3 emberColor = lerp(emberColor1.rgb, emberColor2.rgb, pulse * n1);
                
                float burnIntensity = burnGradient * fireNoise * 1.5 * i.color.a;

                float3 finalColor = i.color.rgb * weavePattern;
                
                float charMask = charGradient * valueNoise(i.texcoord * 15.0);
                finalColor = lerp(finalColor, float3(0.02, 0.02, 0.02), charMask);
                
                finalColor += (emberColor * burnIntensity);

                return fixed4(finalColor, 1.0);
            }
            ENDCG
        }
    }
}