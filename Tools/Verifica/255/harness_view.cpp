// Issue #255 (Doom 3, the view of the player): driver of the parity harness of the first person view. Written for this
// repository (GPL v2 or later). It is linked with the REAL idlib (built as in Tools\Verifica\108, with idMath::Sin, Cos and SinCos
// as the x87 instructions, as the missile and the weapon harnesses) and with the REAL game code that Build-Harness-View.ps1 cuts
// out of Reference\doom3\neo at build time and puts where the @@...@@ markers are (nothing of Doom 3 is stored in the repository):
//   framework\UsercmdGen.h   BUTTON_ZOOM, BUTTON_MLOOK
//   game\Player.h            LAND_DEFLECT_TIME, LAND_RETURN_TIME, loggedAccel_t, influence levels
//   game\Player.cpp          MIN_BOB_SPEED, STEPUP_TIME, idPlayer::BobCycle, UpdateDeltaViewAngles, SetViewAngles,
//                            UpdateViewAngles, DefaultFov, CalcFov, GunTurningOffset, GunAcceleratingOffset,
//                            CalculateViewWeaponPos, GetViewPos, CalculateFirstPersonView; the block of idPlayer::Think from
//                            "log movement changes" to "if we have an active gui" (logged accelerations, centerView, zoomFov)
//                            and the block of idPlayer::Move that smooths the height of the eye
//   game\PlayerView.h/.cpp   screenBlob_t, MAX_SCREEN_BLOBS, IMPULSE_DELAY, idPlayerView::GetScreenBlob, DamageImpulse,
//                            WeaponFireFeedback, AngleOffset
//   game\Actor.cpp           idActor::GetEyePosition
//   game\Weapon.cpp          idWeapon::MuzzleRise, GetWeaponAngleOffsets, GetWeaponTimeOffsets, GetZoomFov
//   game\physics             idPhysics_Base::SetGravity, idPhysics_Actor::SetClipModelAxis, GetGravityAxis
// The cvars are fakes with the defaults of game\gamesys\SysCvar.cpp; sin and cos are the x87 instructions (long double rounded
// to the type of the argument), as the compiler of the original emits them.
//
// Usage: harness_view.exe <scenario.scn> <golden.txt>
//
// SCENARIO (one command per line, '#' lines and empty lines skipped, every command echoed as "CMD <line>"):
//   seed <n>                                      gameLocal.random
//   time <ms> <framenum> <msec>                   gameLocal.time, framenum, msec
//   gravity g(3)                                  physicsObj.SetGravity
//   motion vel(3) push(3) ground crouch stepped stepup    the answers of the player physics
//   health <n> | spectating 0|1 | cinematic 0|1 | camera 0|1 | bobfrac <f> | land <change> <time>
//   spawn a(3)                                    the view part of idPlayer::SpawnToPoint
//   cmd <forward> <right> <pitch> <yaw> <roll> <buttons>  the usercmd of the next think (angles are shorts)
//   weapon <averages> <scale> <max> <time> <offsetscale> <zoomfov>  the offsets of the weapon (0 = no weapon)
//   think                                         the view part of idPlayer::Think (see Think below)
//   weaponpos                                     CalculateViewWeaponPos
//   muzzle <endtime> <maxtime> a(3) o(3)          MuzzleRise of the last weapon position
//   fov                                           CalcFov( true )
//   damage d(3) <kick_time> <kick_amplitude> <dv_time> <blob_time>  idPlayerView::DamageImpulse
//   fire <recoilTime> [a(3)]                      idPlayerView::WeaponFireFeedback
//   kick                                          idPlayerView::AngleOffset
//   bobtable                                      the bobfracsin of every bobCycle & 127
// GOLDEN (floats as their bits, %08X):
//   VIEW eye angles(3) delta(3) cmdangles(3) bobangles(3) bob(3) xyspeed cycle foot fracsin steptime stepdelta origin(3) axis(9)
//   SETANGLES a(3) | WEAPON o(3) a(9) | MUZZLE o(3) a(9) | FOV f | KICK a(3) | IMPULSE finish kick(3) dv lastdamage
//   BLOB x y w h finish start | BOB <cycle> <fracsin> | RANDOM <seed>
#include "../idlib/precompiled.h"
#pragma hdrstop
#include "../idlib/math/Simd_Generic.h"
#include <vector>

static FILE *g_out;
static unsigned int fb( float f ) { unsigned int u; memcpy( &u, &f, 4 ); return u; }
static void PV( const idVec3 &v ) { fprintf( g_out, " %08X %08X %08X", fb( v.x ), fb( v.y ), fb( v.z ) ); }
static void PM( const idMat3 &m ) { for ( int i = 0; i < 3; i++ ) PV( m[i] ); }
static void PA( const idAngles &a ) { fprintf( g_out, " %08X %08X %08X", fb( a.pitch ), fb( a.yaw ), fb( a.roll ) ); }

// the x87 instructions fsin and fcos of the original compiler
static inline float HSin( float a ) { return (float)sinl( (long double)a ); }
static inline double HSin( double a ) { return (double)sinl( (long double)a ); }
static inline float HCos( float a ) { return (float)cosl( (long double)a ); }
static inline double HCos( double a ) { return (double)cosl( (long double)a ); }

@@MODEL_ENUMS@@

@@BUTTONS@@

@@PLAYER_H@@

class HCVar {
public:
	float value;
	HCVar( float v ) : value( v ) {}
	float GetFloat( void ) const { return value; }
	int GetInteger( void ) const { return (int)value; }
	bool GetBool( void ) const { return value != 0.0f; }
};
// the defaults of SysCvar.cpp
static HCVar pm_walkbob( 0.3f ), pm_runbob( 0.4f ), pm_crouchbob( 0.5f ), pm_runpitch( 0.002f ), pm_runroll( 0.005f );
static HCVar pm_bobup( 0.005f ), pm_bobpitch( 0.002f ), pm_bobroll( 0.002f ), pm_stepsize( 16.0f );
static HCVar pm_normalviewheight( 68.0f ), pm_crouchviewheight( 32.0f ), pm_deadviewheight( 10.0f ), pm_crouchrate( 0.87f );
static HCVar pm_minviewpitch( -89.0f ), pm_maxviewpitch( 89.0f ), pm_thirdPersonDeath( 0.0f ), pm_modelView( 0.0f );
static HCVar g_viewNodalX( 0.0f ), g_viewNodalZ( 0.0f ), g_gun_x( 0.0f ), g_gun_y( 0.0f ), g_gun_z( 0.0f ), g_fov( 90.0f );
static HCVar g_kickTime( 1.0f ), g_kickAmplitude( 0.0001f ), g_dvTime( 1.0f ), g_blobTime( 1.0f ), g_blobSize( 1.0f );
static HCVar g_mpWeaponAngleScale( 0.0f );

struct HUsercmd { signed char forwardmove; signed char rightmove; short angles[3]; int buttons; };

// idMaterial and declManager are the ones of Tools\Verifica\108 (engine.h, stubs.cpp)

class idGameLocal {
public:
	idRandom random;
	int time;
	int framenum;
	int msec;
	bool isClient;
	bool isMultiplayer;
	bool inCinematic;
	int localClientNum;
	void *camera;
	int clip;
	idGameLocal( void ) : time( 0 ), framenum( 0 ), msec( 16 ), isClient( false ), isMultiplayer( false ), inCinematic( false ),
		localClientNum( 0 ), camera( NULL ), clip( 0 ) {}
	void *GetCamera( void ) const { return camera; }
};
static idGameLocal gameLocal;

class idPhysics_Base {
public:
	idVec3 gravityVector;
	idVec3 gravityNormal;
	void SetGravity( const idVec3 &newGravity );
};

class HClipModel {
public:
	idVec3 origin;
	void Link( int &clip, void *ent, int newId, const idVec3 &newOrigin, const idMat3 &newAxis ) {}
	const idVec3 &GetOrigin( void ) const { return origin; }
};

class idPhysics_Actor : public idPhysics_Base {
public:
	idMat3 clipModelAxis;
	HClipModel *clipModel;
	void *self;
	idPhysics_Actor( void ) : clipModel( NULL ), self( NULL ) {}
	void SetClipModelAxis( void );
	const idMat3 &GetGravityAxis( void ) const;
	void SetGravityActor( const idVec3 &g ) { SetGravity( g ); SetClipModelAxis(); }
};

class idPhysics_Player : public idPhysics_Actor {
public:
	idVec3 origin, velocity, pushVelocity;
	bool ground, crouch, stepped;
	float stepUp;
	idPhysics_Player( void ) : origin( vec3_origin ), velocity( vec3_origin ), pushVelocity( vec3_origin ), ground( true ),
		crouch( false ), stepped( false ), stepUp( 0.0f ) {}
	const idVec3 &GetOrigin( int id = 0 ) const { return origin; }
	const idVec3 &GetLinearVelocity( int id = 0 ) const { return velocity; }
	const idVec3 &GetPushedLinearVelocity( int id = 0 ) const { return pushVelocity; }
	const idVec3 &GetGravityNormal( void ) const { return gravityNormal; }
	bool HasGroundContacts( void ) const { return ground; }
	bool IsCrouching( void ) const { return crouch; }
	bool HasSteppedUp( void ) const { return stepped; }
	float GetStepUp( void ) const { return stepUp; }
};

class idWeapon {
public:
	int weaponAngleOffsetAverages;
	float weaponAngleOffsetScale, weaponAngleOffsetMax, weaponOffsetTime, weaponOffsetScale;
	int zoomFov;
	int kick_endtime, muzzle_kick_maxtime;
	idAngles muzzle_kick_angles;
	idVec3 muzzle_kick_offset;
	idWeapon( void ) : weaponAngleOffsetAverages( 10 ), weaponAngleOffsetScale( 0.25f ), weaponAngleOffsetMax( 10.0f ),
		weaponOffsetTime( 400.0f ), weaponOffsetScale( 0.005f ), zoomFov( 70 ), kick_endtime( 0 ), muzzle_kick_maxtime( 0 ) {
		muzzle_kick_angles.Zero(); muzzle_kick_offset.Zero();
	}
	void GetWeaponAngleOffsets( int *average, float *scale, float *max );
	void GetWeaponTimeOffsets( float *time, float *scale );
	int GetZoomFov( void );
	void MuzzleRise( idVec3 &origin, idMat3 &axis );
};

template< class type > class idEntityPtr {
public:
	type *p;
	idEntityPtr( void ) : p( NULL ) {}
	type *GetEntity( void ) const { return p; }
};

class idPlayerView {
public:
	int dvFinishTime;
	int kickFinishTime;
	idAngles kickAngles;
	float lastDamageTime;
	screenBlob_t screenBlobs[MAX_SCREEN_BLOBS];
	idPlayerView( void ) : dvFinishTime( 0 ), kickFinishTime( 0 ), lastDamageTime( 0.0f ) {
		kickAngles.Zero(); memset( screenBlobs, 0, sizeof( screenBlobs ) );
	}
	screenBlob_t *GetScreenBlob();
	void DamageImpulse( idVec3 localKickDir, const idDict *damageDef );
	void WeaponFireFeedback( const idDict *weaponDef );
	idAngles AngleOffset() const;
};

class HAnimator {
public:
	jointHandle_t GetJointHandle( const char *name ) const { return INVALID_JOINT; }
	bool GetJointTransform( jointHandle_t joint, int time, idVec3 &offset, idMat3 &axis ) { return false; }
};

class idActor {
public:
	idPhysics_Player physicsObj;
	idVec3 eyeOffset;
	idActor( void ) : eyeOffset( vec3_origin ) {}
	const idPhysics_Player *GetPhysics( void ) const { return &physicsObj; }
	idVec3 GetEyePosition( void ) const;
	float EyeHeight( void ) const { return eyeOffset.z; }
	void SetEyeHeight( float height ) { eyeOffset.z = height; }
};

struct HType { int bit; };
class idAFEntity_Vehicle { public: static HType Type; };
HType idAFEntity_Vehicle::Type = { 1 };
class HMaster { public: bool IsType( const HType &t ) const { return false; } };

class idPlayer : public idActor {
public:
	static const int NUM_LOGGED_VIEW_ANGLES = 64;
	static const int NUM_LOGGED_ACCELS = 16;
	int entityNumber;
	int health;
	bool spectating, noclip, objectiveSystemOpen, fxFov, spawnAnglesSet;
	int influenceActive;
	float influenceFov;
	void *privateCameraView;
	HUsercmd usercmd;
	idAngles viewAngles, deltaViewAngles, cmdAngles, viewBobAngles, spawnAngles;
	idVec3 viewBob;
	int bobCycle, bobFoot;
	float bobfracsin, bobFrac, xyspeed;
	int stepUpTime;
	float stepUpDelta;
	int landChange, landTime;
	idInterpolate<float> zoomFov;
	idInterpolate<float> centerView;
	idAngles loggedViewAngles[NUM_LOGGED_VIEW_ANGLES];
	loggedAccel_t loggedAccel[NUM_LOGGED_ACCELS];
	int currentLoggedAccel;
	idEntityPtr<idWeapon> weapon;
	idPlayerView playerView;
	idVec3 firstPersonViewOrigin;
	idMat3 firstPersonViewAxis;
	idMat3 viewAxis;
	idVec3 modelOffset;
	HAnimator animator;

	idPlayer( void ) : entityNumber( 0 ), health( 100 ), spectating( false ), noclip( false ), objectiveSystemOpen( false ),
		fxFov( false ), spawnAnglesSet( true ), influenceActive( 0 ), influenceFov( 0 ), privateCameraView( NULL ), bobCycle( 0 ),
		bobFoot( 0 ), bobfracsin( 0 ), bobFrac( 0 ), xyspeed( 0 ), stepUpTime( 0 ), stepUpDelta( 0 ), landChange( 0 ), landTime( 0 ),
		currentLoggedAccel( 0 ) {
		memset( &usercmd, 0, sizeof( usercmd ) );
		viewAngles.Zero(); deltaViewAngles.Zero(); cmdAngles.Zero(); viewBobAngles.Zero(); spawnAngles.Zero();
		viewBob.Zero();
		zoomFov.Init( 0, 0, 0, 0 );
		centerView.Init( 0, 0, 0, 0 );
		memset( loggedViewAngles, 0, sizeof( loggedViewAngles ) );
		memset( loggedAccel, 0, sizeof( loggedAccel ) );
		firstPersonViewOrigin.Zero(); firstPersonViewAxis.Identity(); viewAxis.Identity(); modelOffset.Zero();
		SetEyeHeight( pm_normalviewheight.GetFloat() );
	}
	void SetDeltaViewAngles( const idAngles &delta ) { deltaViewAngles = delta; }
	HMaster *GetBindMaster( void ) const { return NULL; }
	void SetAngles( const idAngles &ang ) { fprintf( g_out, "SETANGLES" ); PA( ang ); fprintf( g_out, "\n" ); }
	void BobCycle( const idVec3 &pushVelocity );
	void UpdateDeltaViewAngles( const idAngles &angles );
	void SetViewAngles( const idAngles &angles );
	void UpdateViewAngles( void );
	float DefaultFov( void ) const;
	float CalcFov( bool honorZoom );
	idAngles GunTurningOffset( void );
	idVec3 GunAcceleratingOffset( void );
	void CalculateViewWeaponPos( idVec3 &origin, idMat3 &axis );
	void GetViewPos( idVec3 &origin, idMat3 &axis ) const;
	void CalculateFirstPersonView( void );
	void ThinkView( const HUsercmd &next );
};

// ------------------------------------------------------------------------------------------ the REAL code

#define sin HSin
#define cos HCos
@@BODIES@@
#undef sin
#undef cos

// the view part of idPlayer::Think and idPlayer::Move, in their order: the usercmd, the spawn angles of the first frame, the
// cinematic that stops the moves, the REAL block of the logged accelerations, centerView and zoomFov, the view angles of
// EvaluateControls, the REAL block of Move that smooths the eye, BobCycle, CalculateFirstPersonView
void idPlayer::ThinkView( const HUsercmd &next ) {
	HUsercmd oldCmd = usercmd;
	usercmd = next;
	if ( !spawnAnglesSet ) {
		spawnAnglesSet = true;
		SetViewAngles( spawnAngles );
	}
	if ( objectiveSystemOpen || gameLocal.inCinematic || influenceActive ) {
		usercmd.forwardmove = 0;
		usercmd.rightmove = 0;
	}
@@THINK_BLOCK@@
	UpdateViewAngles();
	float newEyeOffset;
@@MOVE_BLOCK@@
	BobCycle( physicsObj.GetPushedLinearVelocity() );
	CalculateFirstPersonView();
}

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
static idAngles A( const std::vector<idStr> &w, size_t i ) { return idAngles( F( w[i] ), F( w[i + 1] ), F( w[i + 2] ) ); }

int main( int argc, char **argv ) {
	if ( argc < 3 ) { printf( "usage: harness_view <scenario> <golden>\n" ); return 2; }
	static idSIMD_Generic generic;
	SIMDProcessor = &generic;
	Swap_Init();
	idMath::Init();
	idStr::InitMemory();
	idDict::Init();
	idLib::sys = sys;
	idLib::common = common;
	FILE *in = fopen( argv[1], "rb" );
	if ( !in ) { printf( "cannot read %s\n", argv[1] ); return 2; }
	g_out = fopen( argv[2], "wb" );
	if ( !g_out ) { printf( "cannot write %s\n", argv[2] ); return 2; }

	idPlayer player;
	idWeapon weaponObject;
	HUsercmd next;
	memset( &next, 0, sizeof( next ) );
	idVec3 weaponOrigin = vec3_origin;
	idMat3 weaponAxis = mat3_identity;
	gameLocal.random.SetSeed( 0 );
	player.physicsObj.SetGravityActor( idVec3( 0, 0, -1066 ) );

	char buf[4096];
	while ( fgets( buf, sizeof( buf ), in ) ) {
		idStr line( buf );
		line.StripTrailingWhitespace();
		std::vector<idStr> w = Split( line );
		if ( w.empty() || w[0][0] == '#' ) continue;
		fprintf( g_out, "CMD %s\n", line.c_str() );
		const idStr &c = w[0];
		if ( c == "seed" ) { gameLocal.random.SetSeed( I( w[1] ) ); }
		else if ( c == "time" ) { gameLocal.time = I( w[1] ); gameLocal.framenum = I( w[2] ); gameLocal.msec = I( w[3] ); }
		else if ( c == "gravity" ) { player.physicsObj.SetGravityActor( V( w, 1 ) ); }
		else if ( c == "motion" ) {
			player.physicsObj.velocity = V( w, 1 ); player.physicsObj.pushVelocity = V( w, 4 );
			player.physicsObj.ground = I( w[7] ) != 0; player.physicsObj.crouch = I( w[8] ) != 0;
			player.physicsObj.stepped = I( w[9] ) != 0; player.physicsObj.stepUp = F( w[10] );
		}
		else if ( c == "origin" ) { player.physicsObj.origin = V( w, 1 ); }
		else if ( c == "health" ) { player.health = I( w[1] ); }
		else if ( c == "spectating" ) { player.spectating = I( w[1] ) != 0; }
		else if ( c == "cinematic" ) { gameLocal.inCinematic = I( w[1] ) != 0; }
		else if ( c == "camera" ) { gameLocal.camera = I( w[1] ) != 0 ? &player : NULL; }
		else if ( c == "bobfrac" ) { player.bobFrac = F( w[1] ); }
		else if ( c == "land" ) { player.landChange = I( w[1] ); player.landTime = I( w[2] ); }
		else if ( c == "spawn" ) {
			// the view part of idPlayer::SpawnToPoint
			player.viewAngles = ang_zero;
			player.SetDeltaViewAngles( ang_zero );
			player.SetViewAngles( A( w, 1 ) );
			player.spawnAngles = A( w, 1 );
			player.spawnAnglesSet = false;
		}
		else if ( c == "cmd" ) {
			next.forwardmove = (signed char)I( w[1] ); next.rightmove = (signed char)I( w[2] );
			next.angles[0] = (short)I( w[3] ); next.angles[1] = (short)I( w[4] ); next.angles[2] = (short)I( w[5] );
			next.buttons = I( w[6] );
		}
		else if ( c == "weapon" ) {
			if ( I( w[1] ) == 0 ) { player.weapon.p = NULL; }
			else {
				weaponObject.weaponAngleOffsetAverages = I( w[1] ); weaponObject.weaponAngleOffsetScale = F( w[2] );
				weaponObject.weaponAngleOffsetMax = F( w[3] ); weaponObject.weaponOffsetTime = F( w[4] );
				weaponObject.weaponOffsetScale = F( w[5] ); weaponObject.zoomFov = I( w[6] );
				player.weapon.p = &weaponObject;
			}
		}
		else if ( c == "think" ) {
			player.ThinkView( next );
			fprintf( g_out, "VIEW %08X", fb( player.EyeHeight() ) );
			PA( player.viewAngles ); PA( player.deltaViewAngles ); PA( player.cmdAngles ); PA( player.viewBobAngles ); PV( player.viewBob );
			fprintf( g_out, " %08X %d %d %08X %d %08X", fb( player.xyspeed ), player.bobCycle, player.bobFoot, fb( player.bobfracsin ),
				player.stepUpTime, fb( player.stepUpDelta ) );
			PV( player.firstPersonViewOrigin ); PM( player.firstPersonViewAxis ); fprintf( g_out, "\n" );
		}
		else if ( c == "weaponpos" ) {
			player.CalculateViewWeaponPos( weaponOrigin, weaponAxis );
			fprintf( g_out, "WEAPON" ); PV( weaponOrigin ); PM( weaponAxis ); fprintf( g_out, "\n" );
		}
		else if ( c == "muzzle" ) {
			weaponObject.kick_endtime = I( w[1] ); weaponObject.muzzle_kick_maxtime = I( w[2] );
			weaponObject.muzzle_kick_angles = A( w, 3 ); weaponObject.muzzle_kick_offset = V( w, 6 );
			idVec3 o = weaponOrigin; idMat3 a = weaponAxis;
			weaponObject.MuzzleRise( o, a );
			fprintf( g_out, "MUZZLE" ); PV( o ); PM( a ); fprintf( g_out, "\n" );
		}
		else if ( c == "fov" ) { fprintf( g_out, "FOV %08X\n", fb( player.CalcFov( true ) ) ); }
		else if ( c == "damage" ) {
			idDict def;
			def.Set( "kick_time", w[4].c_str() ); def.Set( "kick_amplitude", w[5].c_str() ); def.Set( "dv_time", w[6].c_str() );
			def.Set( "blob_time", w[7].c_str() );
			def.Set( "blob_x", "10" ); def.Set( "blob_y", "20" ); def.Set( "blob_width", "100" ); def.Set( "blob_height", "50" );
			player.playerView.DamageImpulse( V( w, 1 ), &def );
			idPlayerView &pv = player.playerView;
			fprintf( g_out, "IMPULSE %d", pv.kickFinishTime ); PA( pv.kickAngles );
			fprintf( g_out, " %d %08X\n", pv.dvFinishTime, fb( pv.lastDamageTime ) );
			for ( int i = 0; i < MAX_SCREEN_BLOBS; i++ ) {
				const screenBlob_t &b = pv.screenBlobs[i];
				fprintf( g_out, "BLOB %08X %08X %08X %08X %d %d\n", fb( b.x ), fb( b.y ), fb( b.w ), fb( b.h ), b.finishTime, b.startFadeTime );
			}
		}
		else if ( c == "fire" ) {
			idDict def;
			def.Set( "recoilTime", w[1].c_str() );
			if ( w.size() >= 5 ) { def.Set( "recoilAngles", va( "%s %s %s", w[2].c_str(), w[3].c_str(), w[4].c_str() ) ); }
			player.playerView.WeaponFireFeedback( &def );
			fprintf( g_out, "IMPULSE %d", player.playerView.kickFinishTime ); PA( player.playerView.kickAngles ); fprintf( g_out, "\n" );
		}
		else if ( c == "kick" ) { fprintf( g_out, "KICK" ); PA( player.playerView.AngleOffset() ); fprintf( g_out, "\n" ); }
		else if ( c == "bobtable" ) {
			for ( int i = 0; i < 128; i++ ) {
				float f = idMath::Fabs( HSin( ( i & 127 ) / 127.0 * idMath::PI ) );
				fprintf( g_out, "BOB %d %08X\n", i, fb( f ) );
			}
		}
		else { fprintf( g_out, "ERROR unknown command %s\n", c.c_str() ); }
		fprintf( g_out, "RANDOM %d\n", gameLocal.random.GetSeed() );
	}
	fclose( g_out );
	fclose( in );
	return 0;
}
