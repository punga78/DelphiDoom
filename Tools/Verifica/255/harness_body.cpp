// Issue #255 (Doom 3, the animations of the player): driver of the parity harness of idPlayer::AdjustBodyAngles and
// idPlayer::UpdateConditions. Written for this repository (GPL v2 or later). It is linked with the REAL idlib (built as in
// Tools\Verifica\108, with idMath::Sin, Cos and SinCos as the x87 instructions, as the view harness) and with the REAL bodies that
// Build-Harness-Body.ps1 cuts out of Reference\doom3\neo at build time and puts where the @@...@@ markers are (nothing of Doom 3
// is stored in the repository):
//   framework\UsercmdGen.h   BUTTON_RUN
//   game\Player.cpp          MIN_BOB_SPEED, idPlayer::AdjustBodyAngles, idPlayer::UpdateConditions
// The script variables are plain booleans (idScriptBool), the animator writes the joint axis and the synced weights it is given,
// the physics answers what the scenario says, the cvars pm_stamina and pm_staminathreshold are fakes.
//
// Usage: harness_body.exe <scenario.scn> <golden.txt>
//
// SCENARIO (one command per line, '#' lines and empty lines skipped, every command echoed as "CMD <line>"):
//   health <n>                                    health
//   physics <ground> <crouch> vel(3) push(3)      the answers of the player physics
//   cmd <forward> <right> <buttons>               usercmd.forwardmove, rightmove, buttons
//   view <pitch> <yaw>                            viewAngles
//   axis <yaw>                                    viewAxis = idAngles( 0, yaw, 0 ).ToMat3()
//   xyspeed <f> | time <ms> | lastdmg <ms> | influence 0|1 | onground 0|1 | stamina <f> | pmstamina <cvar> <threshold>
//   adjust                                        idPlayer::AdjustBodyAngles
//   conditions                                    idPlayer::UpdateConditions
// GOLDEN (floats as their bits, %08X):
//   BODY turnleft turnright ideal legs legsforward oldviewyaw hipaxis(9) torso(3) legs(3)
//   COND forward backward strafeleft straferight run dead
#include "../idlib/precompiled.h"
#pragma hdrstop
#include "../idlib/math/Simd_Generic.h"
#include <vector>

static FILE *g_out;
static unsigned int fb( float f ) { unsigned int u; memcpy( &u, &f, 4 ); return u; }
static void PV( const idVec3 &v ) { fprintf( g_out, " %08X %08X %08X", fb( v.x ), fb( v.y ), fb( v.z ) ); }
static void PM( const idMat3 &m ) { for ( int i = 0; i < 3; i++ ) PV( m[i] ); }

@@BUTTONS@@

@@PLAYER_CONSTS@@

class HCVar {
public:
	float value;
	HCVar( float v ) : value( v ) {}
	float GetFloat( void ) const { return value; }
};
// pm_stamina and pm_staminathreshold of SysCvar.cpp (the scenario sets the values of player_doommarine)
static HCVar pm_stamina( 24.0f ), pm_staminathreshold( 45.0f );

typedef enum { ANIMCHANNEL_ALL, ANIMCHANNEL_TORSO, ANIMCHANNEL_LEGS, ANIMCHANNEL_HEAD, ANIMCHANNEL_EYELIDS } animChannel_t;
typedef enum { JOINTMOD_NONE, JOINTMOD_LOCAL, JOINTMOD_LOCAL_OVERRIDE, JOINTMOD_WORLD, JOINTMOD_WORLD_OVERRIDE } jointModTransform_t;
typedef int jointHandle_t;

class HScriptBool {
public:
	bool value;
	HScriptBool( void ) : value( false ) {}
	operator bool() const { return value; }
	HScriptBool &operator=( bool v ) { value = v; return *this; }
};

struct HUsercmd { signed char forwardmove; signed char rightmove; int buttons; };

class idGameLocal {
public:
	int time;
	idGameLocal( void ) : time( 0 ) {}
};
static idGameLocal gameLocal;

class HAnimBlend {
public:
	float weights[3];
	HAnimBlend( void ) { weights[0] = weights[1] = weights[2] = 0.0f; }
	bool SetSyncedAnimWeight( int num, float weight ) { weights[num] = weight; return true; }
};

class HAnimator {
public:
	HAnimBlend channels[3];
	idMat3 hipAxis;
	HAnimator( void ) { hipAxis.Identity(); }
	HAnimBlend *CurrentAnim( int channel ) { return &channels[channel]; }
	void SetJointAxis( jointHandle_t joint, jointModTransform_t mod, const idMat3 &axis ) { hipAxis = axis; }
};

class HPhysics {
public:
	bool ground, crouch;
	idVec3 velocity, pushVelocity, gravityNormal;
	HPhysics( void ) : ground( true ), crouch( false ), velocity( vec3_origin ), pushVelocity( vec3_origin ),
		gravityNormal( 0.0f, 0.0f, -1.0f ) {}
	bool HasGroundContacts( void ) const { return ground; }
	bool IsCrouching( void ) const { return crouch; }
	const idVec3 &GetLinearVelocity( int id = 0 ) const { return velocity; }
	const idVec3 &GetPushedLinearVelocity( int id = 0 ) const { return pushVelocity; }
	const idVec3 &GetGravityNormal( void ) const { return gravityNormal; }
};

class idPlayer {
public:
	int health;
	HPhysics physicsObj;
	HUsercmd usercmd;
	idAngles viewAngles;
	idMat3 viewAxis;
	float idealLegsYaw, legsYaw, oldViewYaw;
	bool legsForward;
	jointHandle_t hipJoint;
	HAnimator animator;
	int influenceActive;
	int lastDmgTime;
	float xyspeed;
	float stamina;
	HScriptBool AI_TURN_LEFT, AI_TURN_RIGHT, AI_FORWARD, AI_BACKWARD, AI_STRAFE_LEFT, AI_STRAFE_RIGHT, AI_ONGROUND, AI_RUN, AI_DEAD;

	idPlayer( void ) : health( 100 ), idealLegsYaw( 0.0f ), legsYaw( 0.0f ), oldViewYaw( 0.0f ), legsForward( true ), hipJoint( 1 ),
		influenceActive( 0 ), lastDmgTime( 0 ), xyspeed( 0.0f ), stamina( 24.0f ) {
		memset( &usercmd, 0, sizeof( usercmd ) );
		viewAngles.Zero();
		viewAxis.Identity();
	}
	void AdjustBodyAngles( void );
	void UpdateConditions( void );
};

// ------------------------------------------------------------------------------------------ the REAL code

@@BODIES@@

// ------------------------------------------------------------------------------------------ the driver

static std::vector<idStr> Split( const idStr &line ) {
	std::vector<idStr> r;
	int i = 0;
	while ( i < line.Length() ) {
		while ( i < line.Length() && ( line[i] == ' ' || line[i] == '\t' ) ) i++;
		if ( i >= line.Length() ) break;
		int j = i;
		while ( j < line.Length() && line[j] != ' ' && line[j] != '\t' ) j++;
		r.push_back( line.Mid( i, j - i ) );
		i = j;
	}
	return r;
}
static float F( const idStr &s ) { return (float)atof( s.c_str() ); }
static int I( const idStr &s ) { return atoi( s.c_str() ); }
static idVec3 V( const std::vector<idStr> &w, size_t i ) { return idVec3( F( w[i] ), F( w[i + 1] ), F( w[i + 2] ) ); }

int main( int argc, char **argv ) {
	if ( argc < 3 ) { printf( "usage: harness_body <scenario> <golden>\n" ); return 2; }
	static idSIMD_Generic generic;
	SIMDProcessor = &generic;
	Swap_Init();
	idMath::Init();
	idStr::InitMemory();
	idLib::sys = sys;
	idLib::common = common;
	FILE *in = fopen( argv[1], "rb" );
	if ( !in ) { printf( "cannot read %s\n", argv[1] ); return 2; }
	g_out = fopen( argv[2], "wb" );
	if ( !g_out ) { printf( "cannot write %s\n", argv[2] ); return 2; }

	idPlayer player;
	char buf[4096];
	while ( fgets( buf, sizeof( buf ), in ) ) {
		idStr line( buf );
		line.StripTrailingWhitespace();
		std::vector<idStr> w = Split( line );
		if ( w.empty() || w[0][0] == '#' ) continue;
		fprintf( g_out, "CMD %s\n", line.c_str() );
		const idStr &c = w[0];
		if ( c == "health" ) { player.health = I( w[1] ); }
		else if ( c == "physics" ) {
			player.physicsObj.ground = I( w[1] ) != 0; player.physicsObj.crouch = I( w[2] ) != 0;
			player.physicsObj.velocity = V( w, 3 ); player.physicsObj.pushVelocity = V( w, 6 );
		}
		else if ( c == "cmd" ) {
			player.usercmd.forwardmove = (signed char)I( w[1] ); player.usercmd.rightmove = (signed char)I( w[2] );
			player.usercmd.buttons = I( w[3] );
		}
		else if ( c == "view" ) { player.viewAngles.pitch = F( w[1] ); player.viewAngles.yaw = F( w[2] ); }
		else if ( c == "axis" ) { player.viewAxis = idAngles( 0.0f, F( w[1] ), 0.0f ).ToMat3(); }
		else if ( c == "xyspeed" ) { player.xyspeed = F( w[1] ); }
		else if ( c == "time" ) { gameLocal.time = I( w[1] ); }
		else if ( c == "lastdmg" ) { player.lastDmgTime = I( w[1] ); }
		else if ( c == "influence" ) { player.influenceActive = I( w[1] ); }
		else if ( c == "onground" ) { player.AI_ONGROUND = I( w[1] ) != 0; }
		else if ( c == "stamina" ) { player.stamina = F( w[1] ); }
		else if ( c == "pmstamina" ) { pm_stamina.value = F( w[1] ); pm_staminathreshold.value = F( w[2] ); }
		else if ( c == "adjust" ) {
			player.AdjustBodyAngles();
			fprintf( g_out, "BODY %d %d %08X %08X %d %08X", (int)(bool)player.AI_TURN_LEFT, (int)(bool)player.AI_TURN_RIGHT,
				fb( player.idealLegsYaw ), fb( player.legsYaw ), (int)player.legsForward, fb( player.oldViewYaw ) );
			PM( player.animator.hipAxis );
			for ( int ch = ANIMCHANNEL_TORSO; ch <= ANIMCHANNEL_LEGS; ch++ ) {
				for ( int i = 0; i < 3; i++ ) fprintf( g_out, " %08X", fb( player.animator.channels[ch].weights[i] ) );
			}
			fprintf( g_out, "\n" );
		}
		else if ( c == "conditions" ) {
			player.UpdateConditions();
			fprintf( g_out, "COND %d %d %d %d %d %d\n", (int)(bool)player.AI_FORWARD, (int)(bool)player.AI_BACKWARD,
				(int)(bool)player.AI_STRAFE_LEFT, (int)(bool)player.AI_STRAFE_RIGHT, (int)(bool)player.AI_RUN, (int)(bool)player.AI_DEAD );
		}
		else { fprintf( g_out, "ERROR unknown command %s\n", c.c_str() ); }
	}
	fclose( g_out );
	fclose( in );
	return 0;
}
