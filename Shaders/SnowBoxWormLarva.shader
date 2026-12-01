Shader "Futile/SnowBoxWormLarva"
{
	Properties
	{
		_MainTex ("Texture", 2D) = "white" {}
	}
	SubShader
	{
		Tags {"Queue"="Transparent" "IgnoreProjector"="False" "RenderType"="Transparent"}
		Blend SrcAlpha OneMinusSrcAlpha 
		ZWrite Off
		Lighting Off
		Cull Off 
		BindChannels 
		{
			Bind "Vertex", vertex
			Bind "texcoord", texcoord 
			Bind "Color", color 
		}
		Pass
		{ 
			CGPROGRAM
			#pragma target 4.0
			#pragma vertex vert
			#pragma fragment frag		
			#include "UnityCG.cginc"
			#include "_ShaderFix.cginc"
			#include "_Functions.cginc"
			#include "_RippleClip.cginc"
            #include "_TerrainMask.cginc"

			struct appdata
			{
				float4 vertex : POSITION;
				float2 uv : TEXCOORD0;
			};

			struct v2f
			{
				float2 uv : TEXCOORD0;
				float4 pos : SV_POSITION;
				float2 scrPos : TEXCOORD1;
                float4 clr : COLOR0;
                float time : TEXCOORD2;
                float2 texCoord : TEXCOORD3;
			};
			sampler2D _MainTex;
            sampler2D _PalTex;
            sampler2D _NoiseTex;
            sampler2D _UniNoise;
            sampler2D _LevelTex;
			float4 _spriteRect;
			float4 _MainTex_ST;
			uniform float4 _snowBoxWormBody;
            float _RAIN;

			v2f vert (appdata_full v)
			{
				v2f o;
				o.pos = UnityObjectToClipPos (v.vertex);
				o.uv = TRANSFORM_TEX(v.texcoord, _MainTex);
                o.scrPos = ComputeScreenPos(o.pos).xy;
                o.texCoord = iLerp(_spriteRect.xy,_spriteRect.zw,o.scrPos);
				o.clr = v.color;
                o.time = _RAIN;
				return o;
			}

            float angled(float pos, float tip){
                tip = clamp(tip,0.0001,.9999);
                return lerp(pos/tip,(-pos+1)/(1-tip), step(tip,pos));
            }

            fixed Square(float2 uv, float size){
                return step(abs(uv.x),size)*step(abs(uv.y),size);
            }

			fixed4 frag (v2f i) : SV_Target
            {
                rippleClip(i.scrPos);
                fixed3 color = i.clr.xyz;
                fixed3 light = tex2D(_PalTex,float2(20/32.0, 5/8.0) );
                fixed3 cyan = _snowBoxWormBody.xyz;
                fixed3 dimCyan = color+cyan*.1;
                fixed3 shadow = max(color*.3,.01);
                fixed3 highlight = color+light*0.2;
                fixed retraction = i.clr.w;
                fixed unRetraction = (1-retraction);
                fixed contour = 1;
                color =  light+tex2D(_PalTex,float2(0.5/32.0, 7.5/8.0) )*.3f;
                fixed3 fleshy = fixed3(1,0.3,0.4);
                fixed3 larvaMeat = max(color*fleshy,fleshy*.4);

                fixed fastRetraction = saturate(retraction*1.5);
                fixed fastUnRetraction = 1-fastRetraction;
                fixed pull = i.clr.x*fastUnRetraction;
                fixed variation = fmod(i.clr.z*123,.11)/.11;
                float2 lUV = i.uv*2-1;
                lUV.y*=1.5;
                fixed yOffset = lUV.y-1.3-fastRetraction*3.5+1*pull;
                fixed circleLen = length(float2(lUV.x,lUV.y-.6-fastRetraction*3.5+1*pull));
                fixed circlePulse=saturate(sin(variation+_RAIN*(10+variation*2))-.9);
                fixed circle = step(circleLen,.6+circlePulse);
                fixed dot = step(length(float2(lUV.x,lUV.y+circlePulse*2-.4-fastRetraction*3.5+1*pull)),.15);
                fixed root = step(abs(lUV.x+sin(yOffset*4+_RAIN*(100+variation*10))*lUV.y*.24),.5)*step(abs(lUV.y-1.3-fastRetraction*3.5+1*pull),.7);
                lUV.y*=1.5;
                lUV.y += .5*saturate(unRetraction*2-1);
                lUV.y-=.35;

                fixed mask =step(length(float2(lUV.x*(1+retraction*.4),max(lUV.y,0)-.4-fastRetraction*.5)),1+fastRetraction*.4);
                contour = circle+root;
                contour*=mask;
                mask = saturate(mask);
                fixed3 result =larvaMeat; 
                 result =lerp(result, lerp(cyan*min(.4,i.clr.y),cyan+light*.2,.6-circleLen*.4),circle); 
                 result =lerp(result,result*.8,dot); 

                 return fixed4(result,contour);

                return fixed4(i.clr.xyz,i.clr.w);
			}
            ENDCG
		}
    }
}