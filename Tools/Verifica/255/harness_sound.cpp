// Issue #255 (Doom 3, the sound down to the device): driver of the parity harness of the software mixing of a channel. Written for
// this repository (GPL v2 or later). It is linked with the REAL idlib (built as in Tools\Verifica\108, with the REAL Simd_Generic.cpp:
// MixSoundTwoSpeakerMono/Stereo, MixSoundSixSpeakerMono/Stereo, MixedSoundToSamples) and with the REAL sound code that
// Build-Harness-Sound.ps1 cuts out of Reference\doom3\neo at build time and puts where the @@...@@ markers are (nothing of Doom 3 is
// stored in the repository):
//   sound\snd_world.cpp    idSoundWorldLocal::CalcEars, idSoundWorldLocal::AddChannelContribution (without the OpenAL branch:
//                          useOpenAL is false in a software mixing, the branch is cut out because it names the OpenAL API)
//   sound\snd_system.cpp   idSoundSystemLocal::dB2Scale and the loop of idSoundSystemLocal::Init that fills volumesDB
//   sound\snd_emitter.cpp  idSoundFade::FadeDbAt44kHz
// The classes of snd_local.h are fakes with the members the real code uses. idSoundChannel::GatherChannelSamples is a fake that gives
// the samples of a formula (the same formula is in the Pascal test): the decoder and the cache are not part of this harness.
//
// Usage: harness_sound.exe <scenario.scn> <golden.txt>
//
// SCENARIO (one command per line, '#' and empty lines skipped, every command echoed as "CMD <line>"). A float is the hexadecimal of
// its 32 bits (8 digits), an integer is decimal:
//   cvars volume quadratic occlusion dotbias6 minvolume6 dotbias2 minvolume2 decay sub global clip playdefault
//                                          (quadratic, occlusion, clip and playdefault are 0 or 1; the others floats)
//   listener privateid px py pz a00 a01 a02 a10 a11 a12 a20 a21 a22     listenerPrivateId, listenerPos (meters), listenerAxis
//   emitter listenerid ox oy oz sx sy sz realdistance distance            origin and spatializedOrigin in Doom units
//   channel flags volume mind maxd mask leadin channels default length trigger seed class
//                                          a new channel (lastVolume 0, lastV 0, no fade): parms, speakerMask, leadinVolume, the
//                                          sample (channels, defaultSound, LengthIn44kHzSamples), trigger44kHzTime, the seed of
//                                          its samples, soundClass
//   fade start end startdb enddb           the fade of the channel
//   classfade class start end startdb enddb  soundClassFade[class]
//   clear speakers                         the mix buffer to zero
//   block current speakers                 AddChannelContribution of the channel at that time into the mix buffer
//   flush speakers                         the mix buffer and MixedSoundToSamples of it
//   db value                               dB2Scale
// GOLDEN (floats as their bits, %08X):
//   BLOCK added lastVolume lastV0 lastV1 lastV2 lastV3 lastV4 lastV5
//   MIX f0 .. f15 s0 .. s15                 16 probes of the mix buffer at k * (count - 1) / 15: the floats, then the samples of
//                                           MixedSoundToSamples
//   DB value result
#include "../idlib/precompiled.h"
#pragma hdrstop
#include "../idlib/math/Simd_Generic.h"

static FILE *g_golden;

// sound.h and snd_local.h
static const int SSF_PRIVATE_SOUND = BIT(0);
static const int SSF_ANTI_PRIVATE_SOUND = BIT(1);
static const int SSF_NO_OCCLUSION = BIT(2);
static const int SSF_GLOBAL = BIT(3);
static const int SSF_OMNIDIRECTIONAL = BIT(4);
static const int SSF_LOOPING = BIT(5);
static const int SSF_UNCLAMPED = BIT(7);
const float DOOM_TO_METERS = 0.0254f;
const float SND_EPSILON = 1.0f / 32768.0f;
#define MIXBUFFER_SAMPLES 4096
const int SOUND_MAX_CLASSES = 4;
const int REMOVE_STATUS_SAMPLEFINISHED = 2;

typedef struct {
	float minDistance;
	float maxDistance;
	float volume;
	float shakes;
	int soundShaderFlags;
	int soundClass;
} soundShaderParms_t;

class HarnessCVar {
public:
	float value;
	bool GetBool( void ) const { return value != 0.0f; }
	float GetFloat( void ) const { return value; }
};

class idSoundSample {
public:
	bool defaultSound;
	struct { int nChannels; } objectInfo;
	int length44kHz;
	int LengthIn44kHzSamples( void ) const { return length44kHz; }
};

class idSoundShader {
public:
	int speakerMask;
	float leadinVolume;
};

class idSoundFade {
public:
	int fadeStart44kHz;
	int fadeEnd44kHz;
	float fadeStartVolume;
	float fadeEndVolume;
	float FadeDbAt44kHz( int current44kHz );
};

class idSoundChannel {
public:
	bool triggerState;
	soundShaderParms_t parms;
	idSoundSample *leadinSample;
	const idSoundShader *soundShader;
	bool disallowSlow;
	int trigger44kHzTime;
	idSoundFade channelFade;
	float lastVolume;
	float lastV[6];
	unsigned seed;
	void GatherChannelSamples( int sampleOffset44k, int sampleCount44k, float *dest ) const;
};

class idSlowChannel {
public:
	void AttachSoundChannel( const idSoundChannel *chan ) {}
	void GatherChannelSamples( int sampleOffset44k, int sampleCount44k, float *dest ) {}
};

class idSoundEmitterLocal {
public:
	int listenerId;
	idVec3 origin;
	idVec3 spatializedOrigin;
	float realDistance;
	float distance;
	int removeStatus;
	idSlowChannel GetSlowChannel( const idSoundChannel *chan ) { return idSlowChannel(); }
	void SetSlowChannel( const idSoundChannel *chan, idSlowChannel slow ) {}
	void ResetSlowChannel( const idSoundChannel *chan ) {}
};

class idSoundSystemLocal {
public:
	static HarnessCVar s_playDefaultSound;
	static HarnessCVar s_useOcclusion;
	static HarnessCVar s_slowAttenuate;
	static HarnessCVar s_volume;
	static HarnessCVar s_quadraticFalloff;
	static HarnessCVar s_subFraction;
	static HarnessCVar s_globalFraction;
	static HarnessCVar s_clipVolumes;
	static HarnessCVar s_dotbias6;
	static HarnessCVar s_minVolume6;
	static HarnessCVar s_dotbias2;
	static HarnessCVar s_minVolume2;
	static HarnessCVar s_spatializationDecay;
	static bool useOpenAL;
	float volumesDB[1200];
	struct { int activeSounds; } soundStats;
	float dB2Scale( const float val ) const;
	void InitVolumes( void );
};

HarnessCVar idSoundSystemLocal::s_playDefaultSound;
HarnessCVar idSoundSystemLocal::s_useOcclusion;
HarnessCVar idSoundSystemLocal::s_slowAttenuate;
HarnessCVar idSoundSystemLocal::s_volume;
HarnessCVar idSoundSystemLocal::s_quadraticFalloff;
HarnessCVar idSoundSystemLocal::s_subFraction;
HarnessCVar idSoundSystemLocal::s_globalFraction;
HarnessCVar idSoundSystemLocal::s_clipVolumes;
HarnessCVar idSoundSystemLocal::s_dotbias6;
HarnessCVar idSoundSystemLocal::s_minVolume6;
HarnessCVar idSoundSystemLocal::s_dotbias2;
HarnessCVar idSoundSystemLocal::s_minVolume2;
HarnessCVar idSoundSystemLocal::s_spatializationDecay;
bool idSoundSystemLocal::useOpenAL = false;
idSoundSystemLocal soundSystemLocal;

class idSoundWorldLocal {
public:
	bool slowmoActive;
	float slowmoSpeed;
	int listenerPrivateId;
	idVec3 listenerPos;
	idMat3 listenerAxis;
	idSoundFade soundClassFade[SOUND_MAX_CLASSES];
	void CalcEars( int numSpeakers, idVec3 spatializedOrigin, idVec3 listenerPos, idMat3 listenerAxis, float ears[6],
		float spatialize );
	void AddChannelContribution( idSoundEmitterLocal *sound, idSoundChannel *chan, int current44kHz, int numSpeakers,
		float *finalMixBuffer );
};

// the samples of a channel: the same formula is in the Pascal test (DelphiDoom.Tests.D3Sound.MixGolden)
void idSoundChannel::GatherChannelSamples( int sampleOffset44k, int sampleCount44k, float *dest ) const {
	for ( int i = 0; i < sampleCount44k; i++ ) {
		unsigned u = (unsigned)( sampleOffset44k + i ) * 2654435761u + seed * 40503u;
		dest[i] = (float)( (int)( u >> 16 ) - 32768 );
	}
}

void idSoundSystemLocal::InitVolumes( void ) {
@@VOLUMES@@
}

@@BODIES@@

static unsigned HexBits( const char *text ) { return (unsigned)strtoul( text, NULL, 16 ); }
static float HexFloat( const char *text ) { unsigned u = HexBits( text ); float f; memcpy( &f, &u, 4 ); return f; }
static unsigned FloatBits( float f ) { unsigned u; memcpy( &u, &f, 4 ); return u; }

static idSoundWorldLocal world;
static idSoundEmitterLocal emitter;
static idSoundChannel channel;
static idSoundSample sample;
static idSoundShader shader;
static float realAccum[6 * MIXBUFFER_SAMPLES + 16];
static short shorts[6 * MIXBUFFER_SAMPLES];

int main( int argc, char **argv ) {
	if ( argc < 3 ) {
		fprintf( stderr, "usage: harness_sound <scenario.scn> <golden.txt>\n" );
		return 1;
	}
	static idSIMD_Generic generic;
	SIMDProcessor = &generic;
	idMath::Init();
	FILE *scn = fopen( argv[1], "rt" );
	g_golden = fopen( argv[2], "wb" );
	if ( !scn || !g_golden ) {
		fprintf( stderr, "cannot open the files\n" );
		return 1;
	}
	soundSystemLocal.InitVolumes();
	memset( &world, 0, sizeof( world ) );
	world.listenerAxis.Identity();
	memset( &emitter, 0, sizeof( emitter ) );
	memset( &channel, 0, sizeof( channel ) );
	float *mix = (float *)( ( ( (int)realAccum ) + 15 ) & ~15 );
	char line[2048];
	while ( fgets( line, sizeof( line ), scn ) ) {
		int len = (int)strlen( line );
		while ( len > 0 && ( line[len - 1] == '\n' || line[len - 1] == '\r' ) ) {
			line[--len] = 0;
		}
		if ( len == 0 || line[0] == '#' ) {
			continue;
		}
		fprintf( g_golden, "CMD %s\n", line );
		char *t[40];
		int n = 0;
		char copy[2048];
		strcpy( copy, line );
		for ( char *p = strtok( copy, " " ); p && n < 40; p = strtok( NULL, " " ) ) {
			t[n++] = p;
		}
		if ( !strcmp( t[0], "cvars" ) ) {
			idSoundSystemLocal::s_volume.value = HexFloat( t[1] );
			idSoundSystemLocal::s_quadraticFalloff.value = (float)atoi( t[2] );
			idSoundSystemLocal::s_useOcclusion.value = (float)atoi( t[3] );
			idSoundSystemLocal::s_dotbias6.value = HexFloat( t[4] );
			idSoundSystemLocal::s_minVolume6.value = HexFloat( t[5] );
			idSoundSystemLocal::s_dotbias2.value = HexFloat( t[6] );
			idSoundSystemLocal::s_minVolume2.value = HexFloat( t[7] );
			idSoundSystemLocal::s_spatializationDecay.value = HexFloat( t[8] );
			idSoundSystemLocal::s_subFraction.value = HexFloat( t[9] );
			idSoundSystemLocal::s_globalFraction.value = HexFloat( t[10] );
			idSoundSystemLocal::s_clipVolumes.value = (float)atoi( t[11] );
			idSoundSystemLocal::s_playDefaultSound.value = (float)atoi( t[12] );
		} else if ( !strcmp( t[0], "listener" ) ) {
			world.listenerPrivateId = atoi( t[1] );
			world.listenerPos.Set( HexFloat( t[2] ), HexFloat( t[3] ), HexFloat( t[4] ) );
			for ( int i = 0; i < 3; i++ ) {
				world.listenerAxis[i].Set( HexFloat( t[5 + i * 3] ), HexFloat( t[6 + i * 3] ), HexFloat( t[7 + i * 3] ) );
			}
		} else if ( !strcmp( t[0], "emitter" ) ) {
			emitter.listenerId = atoi( t[1] );
			emitter.origin.Set( HexFloat( t[2] ), HexFloat( t[3] ), HexFloat( t[4] ) );
			emitter.spatializedOrigin.Set( HexFloat( t[5] ), HexFloat( t[6] ), HexFloat( t[7] ) );
			emitter.realDistance = HexFloat( t[8] );
			emitter.distance = HexFloat( t[9] );
		} else if ( !strcmp( t[0], "channel" ) ) {
			memset( &channel, 0, sizeof( channel ) );
			channel.triggerState = true;
			channel.parms.soundShaderFlags = atoi( t[1] );
			channel.parms.volume = HexFloat( t[2] );
			channel.parms.minDistance = HexFloat( t[3] );
			channel.parms.maxDistance = HexFloat( t[4] );
			shader.speakerMask = atoi( t[5] );
			shader.leadinVolume = HexFloat( t[6] );
			sample.objectInfo.nChannels = atoi( t[7] );
			sample.defaultSound = atoi( t[8] ) != 0;
			sample.length44kHz = atoi( t[9] );
			channel.trigger44kHzTime = atoi( t[10] );
			channel.seed = (unsigned)atoi( t[11] );
			channel.parms.soundClass = atoi( t[12] );
			channel.leadinSample = &sample;
			channel.soundShader = &shader;
		} else if ( !strcmp( t[0], "fade" ) ) {
			channel.channelFade.fadeStart44kHz = atoi( t[1] );
			channel.channelFade.fadeEnd44kHz = atoi( t[2] );
			channel.channelFade.fadeStartVolume = HexFloat( t[3] );
			channel.channelFade.fadeEndVolume = HexFloat( t[4] );
		} else if ( !strcmp( t[0], "classfade" ) ) {
			idSoundFade &f = world.soundClassFade[atoi( t[1] )];
			f.fadeStart44kHz = atoi( t[2] );
			f.fadeEnd44kHz = atoi( t[3] );
			f.fadeStartVolume = HexFloat( t[4] );
			f.fadeEndVolume = HexFloat( t[5] );
		} else if ( !strcmp( t[0], "clear" ) ) {
			memset( mix, 0, sizeof( float ) * MIXBUFFER_SAMPLES * atoi( t[1] ) );
		} else if ( !strcmp( t[0], "block" ) ) {
			int before = soundSystemLocal.soundStats.activeSounds;
			world.AddChannelContribution( &emitter, &channel, atoi( t[1] ), atoi( t[2] ), mix );
			fprintf( g_golden, "BLOCK %d %08X", soundSystemLocal.soundStats.activeSounds - before, FloatBits( channel.lastVolume ) );
			for ( int i = 0; i < 6; i++ ) {
				fprintf( g_golden, " %08X", FloatBits( channel.lastV[i] ) );
			}
			fprintf( g_golden, "\n" );
		} else if ( !strcmp( t[0], "flush" ) ) {
			int count = MIXBUFFER_SAMPLES * atoi( t[1] );
			SIMDProcessor->MixedSoundToSamples( shorts, mix, count );
			// 16 probes along the buffer: the floats and the samples (x87 rounds where the Pascal does not: the test has a tolerance)
			fprintf( g_golden, "MIX" );
			for ( int k = 0; k < 16; k++ ) {
				fprintf( g_golden, " %08X", FloatBits( mix[(int)( (long long)k * ( count - 1 ) / 15 )] ) );
			}
			for ( int k = 0; k < 16; k++ ) {
				fprintf( g_golden, " %d", shorts[(int)( (long long)k * ( count - 1 ) / 15 )] );
			}
			fprintf( g_golden, "\n" );
		} else if ( !strcmp( t[0], "db" ) ) {
			fprintf( g_golden, "DB %s %08X\n", t[1], FloatBits( soundSystemLocal.dB2Scale( HexFloat( t[1] ) ) ) );
		} else {
			fprintf( g_golden, "ERROR unknown command\n" );
		}
	}
	fclose( scn );
	fclose( g_golden );
	return 0;
}
