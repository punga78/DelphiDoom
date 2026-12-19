// Issue #255 (Doom 3, the combat): driver of the parity harness of the fire of idWeapon. Written for this repository (GPL v2 or
// later). It is linked with the REAL idlib (built as in Tools\Verifica\108, with idMath::Sin, Cos and SinCos as the x87
// instructions and idMath::FtoiFast as rintf, as the missile and the decal harnesses) and with the REAL game code that
// Build-Harness-Weapon.ps1 cuts out of Reference\doom3\neo at build time and puts where the @@...@@ markers are (nothing of Doom 3 is
// stored in the repository):
//   renderer\Model.h   jointHandle_t
//   game\Weapon.h      ammo_t
//   game\Player.cpp    idInventory::HasAmmo( ammo_t, int ), idInventory::UseAmmo
//   game\Weapon.cpp    idWeapon::GetGlobalJointTransform, AmmoInClip, ClipSize, Event_UseAmmo, Event_AddToClip,
//                      Event_AmmoAvailable, Event_TotalAmmoCount, Event_LaunchProjectiles
// The weapon, its owner, the projectile, the clip and the game are fakes with the members the real code uses.
//
// Usage: harness_weapon.exe <scenario.scn> <golden.txt>
//
// SCENARIO (one command per line, '#' lines and empty lines skipped, every command echoed as "CMD <line>"):
//   seed <n> | time <ms>                          gameLocal.random, gameLocal.time and realClientTime
//   view o(3) a(9)                                playerViewOrigin, playerViewAxis
//   viewweapon o(3) a(9)                          viewWeaponOrigin, viewWeaponAxis
//   def <name> [<k> <v>]...                       an entityDef; '_' in a value is a space
//   projectile <def|->                            projectileDict (the dict of that def, or empty)
//   ammo <type> <required> <clipSize> <powerAmmo> <silent_fire>   the ammo of the weapon def
//   clip <n>                                      ammoClip
//   kick <time> <maxtime>                         muzzle_kick_time and muzzle_kick_maxtime in seconds (SEC2MS)
//   brass <delay> | push v(3) | hidden 0|1 | light 0|1 | barrel <joint>
//   vjoint <n> o(3) a(9)                          a joint of the view model (animator.GetJointTransform)
//   worldmodel o(3) a(9) | wjoint <n> o(3) a(9)   the world model, its physics and a joint of its animator
//   inv <type> <count>                            owner->inventory.ammo[ type ]
//   owner min(3) max(3)                           owner->GetPhysics()->GetAbsBounds()
//   projbounds min(3) max(3) | projaxis a(9)      the physics of every projectile spawned from now on
//   trace <fraction>                              the next result of gameLocal.clip.Translation (default 1)
//   launch <num> <spread> <fuse> <power> <dmg>    idWeapon::Event_LaunchProjectiles
//   useammo <n> | addtoclip <n>                   Event_UseAmmo, Event_AddToClip
//   query                                         AmmoInClip, Event_AmmoAvailable, Event_TotalAmmoCount, ClipSize
//   joint view|world <n>                          GetGlobalJointTransform
// GOLDEN (floats as their bits, %08X):
//   WARNING <text> | ALERT | PARMS diversity timeoffset [world] | FIRED <n> | SPAWN <def> | CREATE p(3) d(3)
//   TRACE s(3) e(3) clipbounds(6) axis(9) mask | LAUNCH p(3) d(3) push(3) fuse power damage | BRASS <delay> | LIGHT | FEEDBACK
//   QUERY clip avail total size | JOINT <0|1> o(3) a(9)
//   STATE clip ammo kick muzzle(3) muzzleaxis(9) smoke | RANDOM <seed>
#include "../idlib/precompiled.h"
#pragma hdrstop
#include "../idlib/math/Simd_Generic.h"
#include <vector>

static FILE *g_out;
static unsigned int fb( float f ) { unsigned int u; memcpy( &u, &f, 4 ); return u; }
static void PV( const idVec3 &v ) { fprintf( g_out, " %08X %08X %08X", fb( v.x ), fb( v.y ), fb( v.z ) ); }
static void PM( const idMat3 &m ) { for ( int i = 0; i < 3; i++ ) PV( m[i] ); }

#define MASK_SHOT_RENDERMODEL ( CONTENTS_SOLID | CONTENTS_RENDERMODEL )
#define AMMO_NUMTYPES 16

@@MODEL_ENUMS@@

@@AMMO_T@@

enum { SHADERPARM_TIMEOFFSET = 4, SHADERPARM_DIVERSITY = 5, MAX_ENTITY_SHADER_PARMS = 12 };

struct HContact { int entityNum; int id; idVec3 point; idVec3 normal; };
typedef struct { float fraction; idVec3 endpos; idMat3 endAxis; HContact c; } trace_t;

class idClipModel {
public:
	idBounds bounds;
	idMat3 axis;
	idClipModel( void ) : axis( mat3_identity ) { bounds.Zero(); }
	const idBounds &GetBounds( void ) const { return bounds; }
	const idMat3 &GetAxis( void ) const { return axis; }
};

class HPhysics {
public:
	idVec3 origin; idMat3 axis; idBounds bounds; idBounds absBounds; idClipModel *clip;
	HPhysics( void ) : origin( vec3_origin ), axis( mat3_identity ), clip( NULL ) { bounds.Zero(); absBounds.Zero(); }
	const idVec3 &GetOrigin( int id = 0 ) const { return origin; }
	const idMat3 &GetAxis( int id = 0 ) const { return axis; }
	const idBounds &GetBounds( int id = -1 ) const { return bounds; }
	const idBounds &GetAbsBounds( int id = -1 ) const { return absBounds; }
	idClipModel *GetClipModel( int id = 0 ) const { return clip; }
};

class HAnimator {
public:
	std::vector<int> joints;
	std::vector<idVec3> origins;
	std::vector<idMat3> axes;
	bool GetJointTransform( jointHandle_t jointHandle, int currentTime, idVec3 &offset, idMat3 &axis ) {
		for ( size_t i = 0; i < joints.size(); i++ ) {
			if ( joints[i] == ( int )jointHandle ) { offset = origins[i]; axis = axes[i]; return true; }
		}
		return false;
	}
};

struct HType { int bit; };
struct HFlags { bool networkSync; };

class idEntity {
public:
	static HType Type;
	int kinds;
	HFlags fl;
	idDict spawnArgs;
	HPhysics physics;
	idEntity( void ) : kinds( 1 ) { fl.networkSync = true; }
	virtual ~idEntity( void ) {}
	bool IsType( const HType &t ) const { return ( kinds & t.bit ) != 0; }
	HPhysics *GetPhysics( void ) { return &physics; }
	void Show( void ) {}
	void Unbind( void ) {}
};
HType idEntity::Type = { 1 };

class idAnimatedEntity : public idEntity {
public:
	HAnimator animator;
	float shaderParms[MAX_ENTITY_SHADER_PARMS];
	idAnimatedEntity( void ) { memset( shaderParms, 0, sizeof( shaderParms ) ); }
	HAnimator *GetAnimator( void ) { return &animator; }
	void SetShaderParm( int parmnum, float value ) { shaderParms[parmnum] = value; }
};

class idProjectile : public idEntity {
public:
	static HType Type;
	idClipModel clipModel;
	static bool ClientPredictionCollide( idEntity *soundEnt, const idDict &projectileDef, const trace_t &collision,
		const idVec3 &velocity, bool addDamageEffect ) { return false; }
	idProjectile( void ) { kinds = 1 | 4; physics.clip = &clipModel; }
	void Create( idEntity *owner, const idVec3 &start, const idVec3 &dir ) {
		fprintf( g_out, "CREATE" ); PV( start ); PV( dir ); fprintf( g_out, "\n" );
	}
	void Launch( const idVec3 &start, const idVec3 &dir, const idVec3 &pushVelocity, const float timeSinceFire = 0.0f,
		const float launchPower = 1.0f, const float dmgPower = 1.0f ) {
		fprintf( g_out, "LAUNCH" ); PV( start ); PV( dir ); PV( pushVelocity );
		fprintf( g_out, " %08X %08X %08X\n", fb( timeSinceFire ), fb( launchPower ), fb( dmgPower ) );
	}
};
HType idProjectile::Type = { 4 };

template< class type > class idEntityPtr {
public:
	type *p;
	idEntityPtr( void ) : p( NULL ) {}
	idEntityPtr &operator=( type *e ) { p = e; return *this; }
	type *GetEntity( void ) const { return p; }
};

class idInventory {
public:
	int ammo[AMMO_NUMTYPES];
	int ammoPredictTime;
	idInventory( void ) : ammoPredictTime( 0 ) { memset( ammo, 0, sizeof( ammo ) ); }
	int HasAmmo( ammo_t type, int amount );
	bool UseAmmo( ammo_t type, int amount );
};

class idPlayer : public idEntity {
public:
	idInventory inventory;
	void AddProjectilesFired( int count ) { fprintf( g_out, "FIRED %d\n", count ); }
	void WeaponFireFeedback( const idDict *weaponDef ) { fprintf( g_out, "FEEDBACK\n" ); }
};

class idThread {
public:
	static float returned;
	static void ReturnFloat( float value ) { returned = value; }
};
float idThread::returned = 0;

struct HDef { idStr name; idDict dict; };
struct HWeaponDef { idDict dict; };

class HClip {
public:
	std::vector<float> fractions;
	bool Translation( trace_t &results, const idVec3 &start, const idVec3 &end, const idClipModel *mdl, const idMat3 &trmAxis,
		int contentMask, const idEntity *passEntity ) {
		fprintf( g_out, "TRACE" ); PV( start ); PV( end );
		if ( mdl ) { PV( mdl->GetBounds()[0] ); PV( mdl->GetBounds()[1] ); } else { PV( vec3_origin ); PV( vec3_origin ); }
		PM( trmAxis );
		fprintf( g_out, " %d\n", contentMask );
		float f = 1.0f;
		if ( !fractions.empty() ) { f = fractions[0]; fractions.erase( fractions.begin() ); }
		memset( &results, 0, sizeof( results ) );
		results.fraction = f;
		results.endpos = start + ( end - start ) * f;
		return f < 1.0f;
	}
};

class idGameLocal {
public:
	idRandom random;
	int time;
	int realClientTime;
	bool isClient;
	bool isServer;
	HClip clip;
	std::vector<HDef *> defs;
	idBounds projBounds;
	idMat3 projAxis;
	idGameLocal( void ) : time( 0 ), realClientTime( 0 ), isClient( false ), isServer( false ), projAxis( mat3_identity ) {
		projBounds.Zero();
	}
	void Warning( const char *fmt, ... ) {
		va_list a; char buf[1024]; va_start( a, fmt ); vsprintf( buf, fmt, a ); va_end( a );
		fprintf( g_out, "WARNING %s\n", buf );
	}
	void Error( const char *fmt, ... ) {
		va_list a; char buf[1024]; va_start( a, fmt ); vsprintf( buf, fmt, a ); va_end( a );
		fprintf( g_out, "ERROR %s\n", buf ); fclose( g_out ); exit( 3 );
	}
	void AlertAI( idEntity *ent ) { fprintf( g_out, "ALERT\n" ); }
	bool SpawnEntityDef( const idDict &args, idEntity **ent = NULL, bool setDefaults = true ) {
		fprintf( g_out, "SPAWN %s\n", args.GetString( "classname" ) );
		idProjectile *p = new idProjectile;
		p->spawnArgs = args;
		p->physics.bounds = projBounds;
		p->physics.axis = projAxis;
		p->clipModel.bounds = projBounds;
		p->clipModel.axis = projAxis;
		*ent = p;
		return true;
	}
};
static idGameLocal gameLocal;

static int EV_Weapon_EjectBrass = 0;

class idWeapon : public idAnimatedEntity {
public:
	bool hidden;
	idDict projectileDict;
	HWeaponDef *weaponDef;
	idPlayer *owner;
	ammo_t ammoType;
	int ammoRequired;
	int clipSize;
	int ammoClip;
	bool powerAmmo;
	bool silent_fire;
	struct { float shaderParms[MAX_ENTITY_SHADER_PARMS]; } renderEntity;
	idEntityPtr<idAnimatedEntity> worldModel;
	jointHandle_t barrelJointView;
	idVec3 muzzleOrigin;
	idMat3 muzzleAxis;
	idVec3 playerViewOrigin;
	idMat3 playerViewAxis;
	idVec3 viewWeaponOrigin;
	idMat3 viewWeaponAxis;
	int kick_endtime;
	int muzzle_kick_time;
	int muzzle_kick_maxtime;
	idVec3 pushVelocity;
	int brassDelay;
	bool lightOn;
	int weaponSmokeStartTime;
	idEntity *projectileEnt;
	idWeapon( void ) : hidden( false ), weaponDef( NULL ), owner( NULL ), ammoType( 0 ), ammoRequired( 0 ), clipSize( 0 ),
		ammoClip( 0 ), powerAmmo( false ), silent_fire( false ), barrelJointView( INVALID_JOINT ), muzzleOrigin( vec3_origin ),
		muzzleAxis( mat3_identity ), playerViewOrigin( vec3_origin ), playerViewAxis( mat3_identity ), viewWeaponOrigin( vec3_origin ),
		viewWeaponAxis( mat3_identity ), kick_endtime( 0 ), muzzle_kick_time( 0 ), muzzle_kick_maxtime( 0 ), pushVelocity( vec3_origin ),
		brassDelay( 0 ), lightOn( false ), weaponSmokeStartTime( 0 ), projectileEnt( NULL ) {
		memset( &renderEntity, 0, sizeof( renderEntity ) );
	}
	bool IsHidden( void ) const { return hidden; }
	void PostEventMS( const int *ev, int time ) { fprintf( g_out, "BRASS %d\n", time ); }
	void MuzzleFlashLight( void ) { fprintf( g_out, "LIGHT\n" ); }
	bool GetGlobalJointTransform( bool viewModel, const jointHandle_t jointHandle, idVec3 &offset, idMat3 &axis );
	int AmmoInClip( void ) const;
	int ClipSize( void ) const;
	void Event_UseAmmo( int amount );
	void Event_AddToClip( int amount );
	void Event_AmmoAvailable( void );
	void Event_TotalAmmoCount( void );
	void Event_LaunchProjectiles( int num_projectiles, float spread, float fuseOffset, float launchPower, float dmgPower );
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
static idMat3 M( const std::vector<idStr> &w, size_t i ) {
	return idMat3( F( w[i] ), F( w[i + 1] ), F( w[i + 2] ), F( w[i + 3] ), F( w[i + 4] ), F( w[i + 5] ), F( w[i + 6] ), F( w[i + 7] ),
		F( w[i + 8] ) );
}

int main( int argc, char **argv ) {
	if ( argc < 3 ) { printf( "usage: harness_weapon <scenario> <golden>\n" ); return 2; }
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

	idWeapon weapon;
	idPlayer player;
	idAnimatedEntity world;
	HWeaponDef weaponDef;
	weaponDef.dict.Set( "classname", "weapon_test" );
	weapon.weaponDef = &weaponDef;
	weapon.owner = &player;
	gameLocal.random.SetSeed( 0 );
	// gameLocal is built before mat3_identity (the order of the static constructors)
	gameLocal.projAxis = mat3_identity;

	char buf[4096];
	while ( fgets( buf, sizeof( buf ), in ) ) {
		idStr line( buf );
		line.StripTrailingWhitespace();
		std::vector<idStr> w = Split( line );
		if ( w.empty() || w[0][0] == '#' ) continue;
		fprintf( g_out, "CMD %s\n", line.c_str() );
		const idStr &c = w[0];
		bool acted = false;
		if ( c == "seed" ) { gameLocal.random.SetSeed( I( w[1] ) ); }
		else if ( c == "time" ) { gameLocal.time = I( w[1] ); gameLocal.realClientTime = gameLocal.time; }
		else if ( c == "view" ) { weapon.playerViewOrigin = V( w, 1 ); weapon.playerViewAxis = M( w, 4 ); }
		else if ( c == "viewweapon" ) { weapon.viewWeaponOrigin = V( w, 1 ); weapon.viewWeaponAxis = M( w, 4 ); }
		else if ( c == "def" ) {
			HDef *d = new HDef; d->name = w[1];
			d->dict.Set( "classname", w[1].c_str() );
			for ( size_t i = 2; i + 1 < w.size(); i += 2 ) {
				idStr value = w[i + 1];
				value.Replace( "_", " " );
				d->dict.Set( w[i].c_str(), value.c_str() );
			}
			gameLocal.defs.push_back( d );
		}
		else if ( c == "projectile" ) {
			weapon.projectileDict.Clear();
			for ( size_t i = 0; i < gameLocal.defs.size(); i++ ) if ( gameLocal.defs[i]->name == w[1] ) weapon.projectileDict = gameLocal.defs[i]->dict;
		}
		else if ( c == "ammo" ) {
			weapon.ammoType = I( w[1] ); weapon.ammoRequired = I( w[2] ); weapon.clipSize = I( w[3] );
			weapon.powerAmmo = I( w[4] ) != 0; weapon.silent_fire = I( w[5] ) != 0;
		}
		else if ( c == "clip" ) { weapon.ammoClip = I( w[1] ); }
		else if ( c == "kick" ) { weapon.muzzle_kick_time = SEC2MS( F( w[1] ) ); weapon.muzzle_kick_maxtime = SEC2MS( F( w[2] ) ); }
		else if ( c == "brass" ) { weapon.brassDelay = I( w[1] ); }
		else if ( c == "push" ) { weapon.pushVelocity = V( w, 1 ); }
		else if ( c == "hidden" ) { weapon.hidden = I( w[1] ) != 0; }
		else if ( c == "light" ) { weapon.lightOn = I( w[1] ) != 0; }
		else if ( c == "barrel" ) { weapon.barrelJointView = ( jointHandle_t )I( w[1] ); }
		else if ( c == "vjoint" ) {
			weapon.animator.joints.push_back( I( w[1] ) ); weapon.animator.origins.push_back( V( w, 2 ) ); weapon.animator.axes.push_back( M( w, 5 ) );
		}
		else if ( c == "worldmodel" ) { world.physics.origin = V( w, 1 ); world.physics.axis = M( w, 4 ); weapon.worldModel = &world; }
		else if ( c == "wjoint" ) {
			world.animator.joints.push_back( I( w[1] ) ); world.animator.origins.push_back( V( w, 2 ) ); world.animator.axes.push_back( M( w, 5 ) );
		}
		else if ( c == "inv" ) { player.inventory.ammo[I( w[1] )] = I( w[2] ); }
		else if ( c == "owner" ) { player.physics.absBounds = idBounds( V( w, 1 ), V( w, 4 ) ); }
		else if ( c == "projbounds" ) { gameLocal.projBounds = idBounds( V( w, 1 ), V( w, 4 ) ); }
		else if ( c == "projaxis" ) { gameLocal.projAxis = M( w, 1 ); }
		else if ( c == "trace" ) { gameLocal.clip.fractions.push_back( F( w[1] ) ); }
		else {
			acted = true;
			if ( c == "launch" ) {
				weapon.Event_LaunchProjectiles( I( w[1] ), F( w[2] ), F( w[3] ), F( w[4] ), F( w[5] ) );
				fprintf( g_out, "PARMS %08X %08X", fb( weapon.renderEntity.shaderParms[SHADERPARM_DIVERSITY] ),
					fb( weapon.renderEntity.shaderParms[SHADERPARM_TIMEOFFSET] ) );
				if ( weapon.worldModel.GetEntity() ) {
					fprintf( g_out, " %08X %08X", fb( world.shaderParms[SHADERPARM_DIVERSITY] ), fb( world.shaderParms[SHADERPARM_TIMEOFFSET] ) );
				}
				fprintf( g_out, "\n" );
			}
			else if ( c == "useammo" ) { weapon.Event_UseAmmo( I( w[1] ) ); }
			else if ( c == "addtoclip" ) { weapon.Event_AddToClip( I( w[1] ) ); }
			else if ( c == "query" ) {
				weapon.Event_AmmoAvailable();
				float avail = idThread::returned;
				weapon.Event_TotalAmmoCount();
				float total = idThread::returned;
				fprintf( g_out, "QUERY %d %08X %08X %d\n", weapon.AmmoInClip(), fb( avail ), fb( total ), weapon.ClipSize() );
			}
			else if ( c == "joint" ) {
				idVec3 offset = vec3_origin; idMat3 axis = mat3_identity;
				bool r = weapon.GetGlobalJointTransform( w[1] == "view", ( jointHandle_t )I( w[2] ), offset, axis );
				fprintf( g_out, "JOINT %d", r ? 1 : 0 ); PV( offset ); PM( axis ); fprintf( g_out, "\n" );
			}
			else { fprintf( g_out, "ERROR unknown command %s\n", c.c_str() ); acted = false; }
		}
		if ( acted ) {
			fprintf( g_out, "STATE %d %d %d", weapon.ammoClip, player.inventory.ammo[weapon.ammoType], weapon.kick_endtime );
			PV( weapon.muzzleOrigin ); PM( weapon.muzzleAxis );
			fprintf( g_out, " %d\n", weapon.weaponSmokeStartTime );
			fprintf( g_out, "RANDOM %d\n", gameLocal.random.GetSeed() );
		}
	}
	fclose( g_out );
	fclose( in );
	return 0;
}
