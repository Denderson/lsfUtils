Shader "Futile/SnowBoxWormLarvaFood"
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
                 float biteTime = i.clr.x*3;
                 i.uv.y-=biteTime*.08;
                 float2 cuv = i.uv*2-1;
                 fixed3 larvaMeat = max(color*fleshy,fleshy*.4);
                 fixed speed =i.clr.y;
                 fixed random = i.clr.z;
                 cuv.y -=0.7;
                 cuv.y *=3;
                 float dent = smoothstep(1,0,abs(cuv.x));
                 float wave = sin(cuv.y*(3-sin(_RAIN*20+sin(_RAIN*24)))-_RAIN*24+dent*1.6*speed+random*111);
                 wave += sin(cuv.y-_RAIN*17+dent*1.6*speed+random*111);
                 float2 dcuv = cuv;
                 fixed noise = tex2D(_NoiseTex,cuv*.14+fixed2(sin(_RAIN*15)*.04,sin(_RAIN*14)*.04)    ).x;
                 fixed bites = tex2D(_NoiseTex,cuv*.1+random).x*.3+i.uv.y- .3+biteTime*.23;
                 fixed deadCrooked = sin((i.uv.y)*PI*(4+(1-speed)*2))*.15*(1-speed);
                 dcuv.x+=wave*.15*speed+deadCrooked;
                 fixed circleLen = length(float2(cuv.x,cuv.y));
                 fixed dot = step(length(float2(cuv.x,cuv.y-.4)),.2);
                 fixed circle = step(circleLen,.70+saturate(sin(random+_RAIN*(15+random*2))-.9)*speed);
                 fixed bitemark = step(0.90,bites);
                 bites = step(bites,1);
                 float tl = .3+i.uv.y*.3-smoothstep(0.5,0.0,i.uv.y)*(.35+(1-speed)*.8);
                 fixed smoothTail = smoothstep(tl+.4,tl-.6,abs(dcuv.x));
                 fixed tail = step(.4,smoothTail)*step(cuv.y,.3);
                 fixed vLines = sin((cuv.x+noise*1.4)*PI*3.5); 
                 contour =circle+tail; 
                 contour *=bites;
                 fixed3 col = lerp((light+cyan*.4)*.5,max(color*fleshy,fleshy*.4),speed);
                 col =lerp(col,col*0.8,smoothstep(1,0.5,smoothTail)); 
                 col = lerp(col,light+cyan*.2,vLines*2*saturate(.9-i.uv.y)*speed);
                 col =lerp(col, lerp(cyan,(cyan+light*.8)*.5,smoothstep(0,.8,circleLen))*(.5+speed*.5),circle); 
                 col =lerp(col,col*.8,dot); 
                 col =lerp(col,cyan*.8+light*.2,bitemark); 
                 return fixed4(col,contour);


                return fixed4(i.clr.xyz,i.clr.w);
			}
            ENDCG
		}
    }
}