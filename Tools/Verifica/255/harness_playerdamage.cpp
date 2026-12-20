// Issue #255 (Doom 3, the player as a target): driver of the parity harness of the damage and of the death of the player.
// Written for this repository (GPL v2 or later). It is linked with the REAL idlib (built as in Tools\Verifica\108, with idMath::Sin,
// Cos, SinCos as the x87 instructions and FtoiFast as rintf, as the view harness) and with the REAL code that
// Build-Harness-PlayerDamage.ps1 cuts out of Reference\doom3\neo at build time and puts where the @@...@@ markers are (nothing of
// Doom 3 is stored in the repository):
//   framework\UsercmdGen.h        BUTTON_ATTACK
//   game\Game_local.h             gameSoundChannel_t
//   game\MultiplayerGame.h        gameType_t
//   game\anim\Anim.h              ANIMCHANNEL_*
//   game\physics\Physics_Player.h pmtype_t
//   game\Player.h                 DEAD_HEARTRATE, BASE_HEARTRATE, the powerups
//   game\Player.cpp               MAX_RESPAWN_TIME, RAGDOLL_DEATH_TIME, idPlayer::CalcDamagePoints, idPlayer::Damage,
//                                 idPlayer::Killed, idPlayer::LookAtKiller, the dynamic protection of idPlayer::Think, the respawn
//                                 of idPlayer::EvaluateControls, the skill block at the end of idPlayer::Spawn
//   game\Actor.cpp                idActor::Pain
// The rest of the player is a fake that writes the calls the port makes: the sounds (every sound start draws a random number of the
// game in the port: the order of the SOUND lines is the order of the draws), the impulse of the view, the physics, the animation
// states, SetWaitState, ClearAllJoints and the view angles. Not written (not ported): the fade of the view, the heart rate, the
// weapon (OwnerDied, DropWeapon), ClearPowerUps, UpdateVisuals.
//
// Usage: harness_playerdamage.exe <scenario.scn> <golden.txt>
//
// SCENARIO (one command per line, '#' lines and empty lines skipped, every command echoed as "CMD <line>"):
//   def <name> [<key> <value>]...                    an entityDef (the damage defs)
//   time <ms> | skill <n> | health <n> | armor <n>
//   cvars <armorProtection> <knockback> <damageScale> <dynamic 0|1>
//   flags <takedamage> <spectating> <cinematic>
//   velocity x y z                                    the velocity of the physics of the player
//   viewyaw <yaw>                                     viewAxis = idAngles( 0, yaw, 0 ).ToMat3()
//   origin <world|self|other|ai> x y z                the origin of an entity (LookAtKiller)
//   pain <pain_delay ms> <pain_threshold> <respawn_delay>
//   allowpain 0|1                                     allowPain
//   anim <name>                                     the animator has the animation
//   prefix <animPrefix> | group <damage group of the location>
//   damage <def> <scale> <location> <inflictor> <attacker> dx dy dz   (world|self|other|ai)
//   think | spawnskill | evaluate <attack 0|1>
// GOLDEN (floats as their bits, %08X): the calls (SOUND, IMPULSE, VELOCITY, KNOCKBACK, MOVETYPE, CONTENTS, STOPSOUND, ANIMSTATE,
// VIEWANGLES, WARNING) and after every command
//   STATE health armor lastDmgTime lastArmorPulse damageScale armorProtection AI_PAIN AI_DEAD noknockback minRespawn maxRespawn
//         forceRespawn painDebounce lastDamageDef lastDamageDir(3) lastDamageLocation session
#include "../idlib/precompiled.h"
#pragma hdrstop
#include "../idlib/math/Simd_Generic.h"
#include <vector>

static FILE *g_out;
static unsigned int fb( float f ) { unsigned int u; memcpy( &u, &f, 4 ); return u; }
static void PV( const idVec3 &v ) { fprintf( g_out, " %08X %08X %08X", fb( v.x ), fb( v.y ), fb( v.z ) ); }

@@BUTTONS@@

#define SCHANNEL_ANY 0
#define SCHANNEL_ONE 1
@@CHANNELS@@
typedef int s_channelType;

@@GAMETYPE@@

@@ANIMCHANNELS@@

@@PMTYPE@@

@@PLAYER_H@@

@@PLAYER_CONSTS@@

const int INVALID_JOINT = -1;
typedef int jointHandle_t;
enum { TH_PHYSICS = 2 };

class HCVar {
public:
	float value;
	HCVar( float v ) : value( v ) {}
	float GetFloat( void ) const { return value; }
	int GetInteger( void ) const { return (int)value; }
	bool GetBool( void ) const { return value != 0.0f; }
	void SetFloat( float v ) { value = v; }
	void SetInteger( int v ) { value = (float)v; }
};
// the defaults of SysCvar.cpp
static HCVar g_knockback( 1000.0f ), g_damageScale( 1.0f ), g_armorProtection( 0.3f ), g_armorProtectionMP( 0.6f ),
	g_useDynamicProtection( 1.0f ), g_skill( 1.0f ), g_testDeath( 0.0f ), g_debugDamage( 0.0f ), pm_modelView( 0.0f ),
	g_healthTakeTime( 5.0f );

class idDeclEntityDef {
public:
	idDict dict;
	int index;
	idStr name;
	int Index( void ) const { return index; }
};

class idTypeInfo {
public:
	const idTypeInfo *super;
	idTypeInfo( const idTypeInfo *s ) : super( s ) {}
	bool IsType( const idTypeInfo &t ) const { for ( const idTypeInfo *p = this; p; p = p->super ) { if ( p == &t ) return true; } return false; }
};

class HPhysics {
public:
	idVec3 origin;
	idVec3 velocity;
	HPhysics( void ) : origin( vec3_origin ), velocity( vec3_origin ) {}
	const idVec3 &GetOrigin( int id = 0 ) const { return origin; }
	const idVec3 &GetLinearVelocity( int id = 0 ) const { return velocity; }
	void SetLinearVelocity( const idVec3 &v, int id = 0 ) { velocity = v; fprintf( g_out, "VELOCITY" ); PV( v ); fprintf( g_out, "\n" ); }
	void SetKnockBack( const int t ) { fprintf( g_out, "KNOCKBACK %d\n", t ); }
	void SetMovementType( const pmtype_t t ) { fprintf( g_out, "MOVETYPE %d\n", (int)t ); }
	void SetContents( int c, int id = -1 ) { fprintf( g_out, "CONTENTS %d\n", c ); }
};

class idEntity {
public:
	static idTypeInfo Type;
	const idTypeInfo *type;
	int entityNumber;
	HPhysics physics;
	idEntity( void ) : type( &Type ), entityNumber( 0 ) {}
	bool IsType( const idTypeInfo &t ) const { return type->IsType( t ); }
	HPhysics *GetPhysics( void ) { return &physics; }
	virtual void DamageFeedback( idEntity *victim, idEntity *inflictor, int &damage ) {}
};
idTypeInfo idEntity::Type( NULL );
class idActor;
class idAI : public idEntity { public: static idTypeInfo Type; idAI( void ) { type = &Type; } };

struct HUsercmd { int buttons; };

class idGameLocal {
public:
	int time;
	bool isClient, isMultiplayer, inCinematic;
	gameType_t gameType;
	idDict serverInfo;
	idEntity *world;
	idStr sessionCommand;
	idList<idDeclEntityDef *> defs;
	struct HMp { void PlayerDeath( idEntity *, idEntity *, bool ) {} } mpGame;
	idGameLocal( void ) : time( 0 ), isClient( false ), isMultiplayer( false ), inCinematic( false ), gameType( GAME_SP ), world( NULL ) {}
	const idDeclEntityDef *FindEntityDef( const char *name, bool makeDefault = true ) const {
		for ( int i = 0; i < defs.Num(); i++ ) { if ( defs[i]->name == name ) return defs[i]; }
		return NULL;
	}
	void Printf( const char *fmt, ... ) {}
	void Warning( const char *fmt, ... ) {
		char b[1024]; va_list a; va_start( a, fmt ); vsprintf( b, fmt, a ); va_end( a ); fprintf( g_out, "WARNING %s\n", b );
	}
};
static idGameLocal gameLocal;

class HAnimator {
public:
	idStrList anims;
	bool HasAnim( const char *name ) const { return anims.FindIndex( idStr( name ) ) >= 0; }
	const char *GetJointName( int joint ) const { return ""; }
	void ClearAllJoints( void ) { fprintf( g_out, "CLEARJOINTS\n" ); }
};
class HAF { public: bool IsLoaded( void ) const { return false; } bool IsActive( void ) const { return false; } void Rest( void ) {} };
class HPlayerView {
public:
	void DamageImpulse( idVec3 localKickDir, const idDict *damageDef ) { fprintf( g_out, "IMPULSE" ); PV( localKickDir ); fprintf( g_out, "\n" ); }
	void Fade( idVec4 color, int time ) {}
};
class HHeart { public: void Init( int, int, int, int ) {} };
class HWeapon { public: void OwnerDied( void ) {} };
class HWeaponPtr { public: HWeapon w; HWeapon *GetEntity( void ) { return &w; } };
struct HFlags { bool takedamage; bool noknockback; };
class HInventory { public: int armor; };
class HScriptBool {
public:
	bool value;
	HScriptBool( void ) : value( false ) {}
	operator bool() const { return value; }
	HScriptBool &operator=( bool v ) { value = v; return *this; }
};

class idActor : public idEntity {
public:
	static idTypeInfo Type;
	int health;
	HFlags fl;
	HAF af;
	HAnimator animator;
	idDict spawnArgs;
	idStr animPrefix, painAnim, damageGroup;
	int pain_debounce_time, pain_delay, pain_threshold, painTime;
	bool allowPain;
	int team;
	idMat3 viewAxis;
	idActor( void ) : health( 100 ), pain_debounce_time( 0 ), pain_delay( 0 ), pain_threshold( 0 ), painTime( 0 ), allowPain( false ),
		team( 0 ) { type = &Type; fl.takedamage = true; fl.noknockback = false; viewAxis.Identity(); }
	bool StartSound( const char *name, const s_channelType channel, int flags, bool broadcast, int *length ) {
		fprintf( g_out, "SOUND %s %d\n", name, channel ); return true;
	}
	void StopSound( const s_channelType channel, bool broadcast ) { fprintf( g_out, "STOPSOUND %d\n", channel ); }
	void BecomeActive( int flags ) {}
	const char *GetDamageGroup( int location ) { return damageGroup.c_str(); }
	int GetDamageForLocation( int damage, int location ) { return damage; }
	void SetAnimState( int channel, const char *name, int blendFrames ) {
		fprintf( g_out, "ANIMSTATE %d %s %d\n", channel, name, blendFrames );
		if ( channel == ANIMCHANNEL_TORSO || channel == ANIMCHANNEL_LEGS ) allowPain = true;
	}
	void SetWaitState( const char *name ) { fprintf( g_out, "WAITSTATE%s%s\n", name[0] ? " " : "", name ); }
	bool StartRagdoll( void ) { return false; }
	bool Pain( idEntity *inflictor, idEntity *attacker, int damage, const idVec3 &dir, int location );
};
idTypeInfo idActor::Type( &idEntity::Type );
idTypeInfo idAI::Type( &idEntity::Type );

class idPlayer : public idActor {
public:
	static idTypeInfo Type;
	bool noclip, spectating, godmode, isTelefragged, gibDeath, gibsLaunched, isChatting, forceRespawn, healthTake;
	int influenceActive, lastArmorPulse, lastDmgTime, blink_time, minRespawnTime, maxRespawnTime, nextHealthTake;
	int lastDamageDef, lastDamageLocation;
	idVec3 lastDamageDir, gibsDir;
	HInventory inventory;
	HPhysics &physicsObj;
	HPlayerView playerView;
	HHeart heartInfo;
	HWeaponPtr weapon;
	HUsercmd usercmd;
	HScriptBool AI_PAIN, AI_DEAD;
	idPlayer( void ) : noclip( false ), spectating( false ), godmode( false ), isTelefragged( false ), gibDeath( false ),
		gibsLaunched( false ), isChatting( false ), forceRespawn( false ), healthTake( false ), influenceActive( 0 ), lastArmorPulse( -10000 ),
		lastDmgTime( 0 ), blink_time( 0 ), minRespawnTime( 0 ), maxRespawnTime( 0 ), nextHealthTake( 0 ), lastDamageDef( -1 ),
		lastDamageLocation( -1 ), lastDamageDir( vec3_origin ), gibsDir( vec3_origin ), physicsObj( physics ) {
		type = &Type; inventory.armor = 0; usercmd.buttons = 0;
	}
	bool PowerUpActive( int powerup ) const { return false; }
	void AdjustHeartRate( int target, float timeInSecs, float delay, bool force ) {}
	void DropWeapon( bool died ) {}
	void ClearPowerUps( void ) {}
	void UpdateVisuals( void ) {}
	void SetViewAngles( const idAngles &angles ) {
		fprintf( g_out, "VIEWANGLES %08X %08X %08X\n", fb( angles.pitch ), fb( angles.yaw ), fb( angles.roll ) );
	}
	void CalcDamagePoints( idEntity *inflictor, idEntity *attacker, const idDict *damageDef, const float damageScale, const int location,
		int *health, int *armor );
	void Damage( idEntity *inflictor, idEntity *attacker, const idVec3 &dir, const char *damageDefName, const float damageScale,
		const int location );
	void Killed( idEntity *inflictor, idEntity *attacker, int damage, const idVec3 &dir, int location );
	void LookAtKiller( idEntity *inflictor, idEntity *attacker );
	void HThinkProtection( void );
	void HEvaluateRespawn( void );
	void HSpawnSkill( void );
};
idTypeInfo idPlayer::Type( &idActor::Type );

// ------------------------------------------------------------------------------------------ the REAL code

@@BODIES@@

void idPlayer::HThinkProtection( void ) {
	if ( !gameLocal.isMultiplayer ) {
@@THINK_BLOCK@@
	}
}

void idPlayer::HEvaluateRespawn( void ) {
@@RESPAWN_BLOCK@@
}

void idPlayer::HSpawnSkill( void ) {
@@SPAWN_BLOCK@@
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

int main( int argc, char **argv ) {
	if ( argc < 3 ) { printf( "usage: harness_playerdamage <scenario> <golden>\n" ); return 2; }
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

	idEntity world;
	idEntity other;
	idAI ai;
	idPlayer player;
	gameLocal.world = &world;
	char buf[4096];
	while ( fgets( buf, sizeof( buf ), in ) ) {
		idStr line( buf );
		line.StripTrailingWhitespace();
		std::vector<idStr> w = Split( line );
		if ( w.empty() || w[0][0] == '#' ) continue;
		fprintf( g_out, "CMD %s\n", line.c_str() );
		const idStr &c = w[0];
		idEntity *party[4] = { &world, &player, &other, &ai };
		const char *names[4] = { "world", "self", "other", "ai" };
		if ( c == "def" ) {
			idDeclEntityDef *d = new idDeclEntityDef;
			d->name = w[1];
			d->index = gameLocal.defs.Num();
			for ( size_t i = 2; i + 1 < w.size(); i += 2 ) d->dict.Set( w[i], w[i + 1] );
			gameLocal.defs.Append( d );
		}
		else if ( c == "time" ) { gameLocal.time = I( w[1] ); }
		else if ( c == "skill" ) { g_skill.value = (float)I( w[1] ); }
		else if ( c == "health" ) { player.health = I( w[1] ); }
		else if ( c == "armor" ) { player.inventory.armor = I( w[1] ); }
		else if ( c == "cvars" ) {
			g_armorProtection.value = F( w[1] ); g_knockback.value = F( w[2] ); g_damageScale.value = F( w[3] );
			g_useDynamicProtection.value = F( w[4] );
		}
		else if ( c == "flags" ) {
			player.fl.takedamage = I( w[1] ) != 0; player.spectating = I( w[2] ) != 0; gameLocal.inCinematic = I( w[3] ) != 0;
		}
		else if ( c == "velocity" ) { player.physics.velocity = V( w, 1 ); }
		else if ( c == "viewyaw" ) { player.viewAxis = idAngles( 0.0f, F( w[1] ), 0.0f ).ToMat3(); }
		else if ( c == "origin" ) {
			for ( int k = 0; k < 4; k++ ) { if ( w[1] == names[k] ) party[k]->physics.origin = V( w, 2 ); }
		}
		else if ( c == "pain" ) {
			player.pain_delay = I( w[1] ); player.pain_threshold = I( w[2] ); player.spawnArgs.Set( "respawn_delay", w[3] );
		}
		else if ( c == "allowpain" ) { player.allowPain = I( w[1] ) != 0; }
		else if ( c == "anim" ) { player.animator.anims.Append( w[1] ); }
		else if ( c == "prefix" ) { player.animPrefix = w[1]; }
		else if ( c == "group" ) { player.damageGroup = ( w.size() > 1 ) ? w[1] : idStr( "" ); }
		else if ( c == "damage" ) {
			idEntity *inflictor = NULL, *attacker = NULL;
			for ( int k = 0; k < 4; k++ ) {
				if ( w[4] == names[k] ) inflictor = party[k];
				if ( w[5] == names[k] ) attacker = party[k];
			}
			player.Damage( inflictor, attacker, V( w, 6 ), w[1].c_str(), F( w[2] ), I( w[3] ) );
		}
		else if ( c == "think" ) { player.HThinkProtection(); }
		else if ( c == "spawnskill" ) { player.HSpawnSkill(); }
		else if ( c == "evaluate" ) {
			player.usercmd.buttons = ( I( w[1] ) != 0 ) ? BUTTON_ATTACK : 0;
			player.HEvaluateRespawn();
		}
		else { fprintf( g_out, "ERROR unknown command %s\n", c.c_str() ); }
		const char *defName = "-";
		if ( player.lastDamageDef >= 0 ) defName = gameLocal.defs[player.lastDamageDef]->name.c_str();
		fprintf( g_out, "STATE %d %d %d %d %08X %08X %d %d %d %d %d %d %d %s", player.health, player.inventory.armor, player.lastDmgTime,
			player.lastArmorPulse, fb( g_damageScale.value ), fb( g_armorProtection.value ), (int)(bool)player.AI_PAIN,
			(int)(bool)player.AI_DEAD, (int)player.fl.noknockback, player.minRespawnTime, player.maxRespawnTime, (int)player.forceRespawn,
			player.pain_debounce_time, defName );
		PV( player.lastDamageDir );
		fprintf( g_out, " %d %s\n", player.lastDamageLocation, gameLocal.sessionCommand.Length() ? gameLocal.sessionCommand.c_str() : "-" );
	}
	fclose( g_out );
	fclose( in );
	return 0;
}
