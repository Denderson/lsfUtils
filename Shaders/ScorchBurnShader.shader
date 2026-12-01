Shader "Futile/ScorchBurnShader"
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

            float noise(float2 p)
            {
                float2 i = floor(p);
                float2 f = frac(p);
                float2 u = f * f * (3.0 - 2.0 * f);

                return lerp(
                    lerp(hash(i + float2(0.0, 0.0)), hash(i + float2(1.0, 0.0)), u.x),
                    lerp(hash(i + float2(0.0, 1.0)), hash(i + float2(1.0, 1.0)), u.x),
                    u.y
                );
            }

            fixed4 frag(v2f i) : SV_Target
            {
                float4 emberColor1 = float4(0.9, 0.1, 0.0, 1.0);
                float4 emberColor2 = float4(1.0, 0.7, 0.1, 1.0);
                float3 darkCharcoal = float3(0.04, 0.04, 0.04);

                float time = _Time.y;
                
                float n1 = noise(i.texcoord * 15.0 - float2(0, time * 0.4));
                float n2 = noise(i.texcoord * 20.0 + float2(time * 0.3, 0));
                
                float fireNoise = n1 * n2 * 2.5; 

                float pulse = sin(time * 5.0) * 0.5 + 0.5; 
                float3 glowingEmberColor = lerp(emberColor1.rgb, emberColor2.rgb, pulse * n1);
                
                float burnIntensity = fireNoise * 1.0 * i.color.a;

                float3 finalColor = darkCharcoal + (glowingEmberColor * burnIntensity);

                return fixed4(finalColor, 1.0);
            }
            ENDCG
        }
    }
}