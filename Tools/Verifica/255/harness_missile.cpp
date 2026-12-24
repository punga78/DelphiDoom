// Issue #255 (Doom 3, the combat): driver of the parity harness of the missiles of idAI. Written for this repository (GPL v2 or
// later). It is linked with the REAL idlib (built as in Tools\Verifica\108, idMath::SinCos as sinl/cosl like the world harness)
// and with the REAL game code that Build-Harness-Missile.ps1 cuts out of Reference\doom3\neo at build time and puts where the
// @@...@@ markers are (nothing of Doom 3 is stored in the repository):
//   renderer\Model.h       jointHandle_t
//   game\ai\AI.cpp         the projectile block of idAI::Spawn (wrapped in idAI::SpawnProjectile), CreateProjectileClipModel,
//                          GetAimDir, CreateProjectile, LaunchProjectile, GetMuzzle, TriggerWeaponEffects
//   game\ai\AI_events.cpp  idAI::Event_LaunchMissile, idAI::Event_CanHitEnemyFromJoint, idAI::Event_CanHitEnemy,
//                          idAI::Event_CanHitEnemyFromAnim
//   game\Actor.cpp         idActor::GetAIAimTargets (as idActor::RealAIAimTargets, used after "targeteye")
//   game\ai\AI_pathing.cpp ballistics_t, Ballistics, HeightForTrajectory, idAI::TestTrajectory, idAI::PredictTrajectory
//   game\Projectile.cpp    idProjectile::GetVelocity, idProjectile::GetGravity
//   game\ai\AI.cpp         (the melee) idAI::DamageFeedback, DirectDamage, TestMelee, AttackMelee, EndAttack
//   game\ai\AI_events.cpp  (the melee) idAI::Event_AttackMelee, Event_DirectDamage, Event_MeleeAttackToJoint,
//                          Event_TestMeleeAttack
//   game\Game_local.h      gameSoundChannel_t; game\Player.h SAVING_THROW_TIME
// The monster, the projectile, the target, the clip, the game and the render world are fakes with the members the real code uses.
//
// Usage: harness_missile.exe <scenario.scn> <golden.txt>
//
// SCENARIO (one command per line, '#' lines and empty lines skipped, every command echoed as "CMD <line>"):
//   seed <n> | time <ms> | entnum <n> | name <s> | yaw <f>        gameLocal.random, gameLocal.time, the monster
//   view a(9) | origin v(3) | bounds min(3) max(3) | abs min(3) max(3) | gravnormal v(3) | gravaxis a(9)   the monster physics
//   key <k> <v>                                 a spawn argument of the monster
//   def <name> [<k> <v>]...                     an entityDef (gameLocal.FindEntityDefDict); '_' in a value is a space
//   projbounds min(3) max(3) | projaxis a(9)    the clip model of every projectile spawned from now on
//   joint <name> o(3) a(9)                      GetJointWorldTransform of a joint of the monster
//   trace <fraction> none|world|target|ai       the next result of gameLocal.clip.Translation (default: 1 none)
//   target none|entity|actor | targetabs min(3) max(3) | targetaim head(3) chest(3)   the aim (actor: GetAIAimTargets)
//   targetorigin v(3) | targeteye eyeoffset(3) boundsmin(3) boundsmax(3)   the actor: its origin; from then on the real
//                                               GetAIAimTargets with that EyeOffset and those bounds, GetEyePosition = origin + offset
//   enemy <0|1> lastsight(3)                    idAI::enemy is the actor (1) or none, lastVisibleEnemyPos
//   modeloffset v(3)                            idAI::modelOffset
//   canhit <joint> <visible 0|1>                idAI::Event_CanHitEnemyFromJoint with AI_ENEMY_VISIBLE (joints are model space)
//   team <n> | aieye v(3)                       idAI::team, the eye offset of the monster (GetEyePosition = origin + offset)
//   other <team>                                an idAI of that team, hit by 'trace <f> ai'
//   anim <name> offset(3)                       an animation of the legs (GetAnim gives 1, 2... in this order, no random
//                                               number) with its missileLaunchOffset
//   canhitenemy <visible 0|1>                   idAI::Event_CanHitEnemy with AI_ENEMY_VISIBLE
//   canhitanim <name> <visible 0|1>             idAI::Event_CanHitEnemyFromAnim with AI_ENEMY_VISIBLE
//   spawn                                       the projectile part of idAI::Spawn
//   launch <joint|-> <clamp 0|1>                idAI::LaunchProjectile( joint, target, clamp )
//   aim f(3)                                    idAI::GetAimDir( f, target, this, dir )
//   missile o(3) a(3)                           idAI::Event_LaunchMissile
//   muzzle <joint|->                            idAI::GetMuzzle
//   ballistics s(3) e(3) speed gravity          Ballistics
//   melee <range>                               idAI::melee_range
//   meleeenemy none|actor                       idAI::enemy (the actor of 'target actor', the entity 0 of the traces)
//   targetplayer <0|1>                          the actor is an idPlayer (IsType)
//   victim <health> <takedamage 0|1>            health and fl.takedamage of the actor
//   calc <damage>                               the damage that idPlayer::CalcDamagePoints gives (before DamageFeedback)
//   savingthrow <ms> | skill <n>                idPlayer::lastSavingThrowTime, g_skill
//   attackname <name>                           idAI::attack (EndAttack clears it)
//   testmelee                                   idAI::Event_TestMeleeAttack
//   attackmelee <def>                           idAI::Event_AttackMelee
//   directdamage <def> actor|world              idAI::Event_DirectDamage on the actor or on the world entity
//   meleejoint <joint> <def>                    idAI::Event_MeleeAttackToJoint (traces: 'trace')
//   feedback self|enemy|other projectile|entity <damage>   idAI::DamageFeedback
// GOLDEN (floats as their bits, %08X):
//   SPAWN <def> | CREATE p(3) d(3) | LAUNCH p(3) d(3) push(3) time power damage | DELETE
//   TRACE s(3) e(3) clipbounds(6) axis(9) mask      gameLocal.clip.Translation (clipbounds 0 for a point)
//   FLASH timeoffset diversity                       the shader parms of TriggerWeaponEffects
//   RETURN <0|1>                                     idThread::ReturnEntity (1: a projectile) or ReturnInt, after the event
//   MEASURE radius speed gravity(3) | RESULT <0|1> | AIM <0|1> dir(3) | MUZZLE o(3) | BAL n (angle time)*n
//   WARNING <text> | RANDOM <seed>
//   SOUND <shader> <channel>                         StartSoundShader (it draws the diversity)
//   CALC <damage> | PRINT <text> | DAMAGE <victim> dir(3) <def> scale location | TRACEENT s(3) e(3) mask
//   STATE <AI_HIT_ENEMY> <lastAttackTime> <lastSavingThrowTime> <attack>   after a melee command
//   FEEDBACK <damage> <AI_HIT_ENEMY>
#include "../idlib/precompiled.h"
#pragma hdrstop
#include "../idlib/math/Simd_Generic.h"
#include <vector>

static FILE *g_out;
static unsigned int fb( float f ) { unsigned int u; memcpy( &u, &f, 4 ); return u; }
static void PV( const idVec3 &v ) { fprintf( g_out, " %08X %08X %08X", fb( v.x ), fb( v.y ), fb( v.z ) ); }
static void PM( const idMat3 &m ) { for ( int i = 0; i < 3; i++ ) PV( m[i] ); }

#define gameRenderWorld hGameRenderWorld
#define MASK_SHOT_RENDERMODEL ( CONTENTS_SOLID | CONTENTS_RENDERMODEL )
#define MASK_SHOT_BOUNDINGBOX ( CONTENTS_SOLID | CONTENTS_BODY )

@@MODEL_ENUMS@@

enum { SHADERPARM_TIMEOFFSET = 4, SHADERPARM_DIVERSITY = 5, MAX_ENTITY_SHADER_PARMS = 12 };
static const int ANIMCHANNEL_LEGS = 2;

struct HCVarBool { bool value; bool GetBool( void ) const { return value; } };
static HCVarBool ai_debugTrajectory = { false };
static HCVarBool g_muzzleFlash = { true };
static HCVarBool ai_debugMove = { false };
struct HCVarInt { int value; int GetInteger( void ) const { return value; } };
static HCVarInt g_skill = { 1 };

// the sound channels of the game (cut out of Game_local.h) over the values of sound.h
static const int SCHANNEL_ANY = 0;
static const int SCHANNEL_ONE = 1;
typedef int s_channelType;
@@SOUND_CHANNELS@@
@@SAVING_THROW@@

// declManager->FindSound: a shader for every name, "_emptyName" for an empty one (idDeclManagerLocal::FindType)
class HSoundShader { public: idStr name; };
class HDeclManager {
public:
	std::vector<HSoundShader *> shaders;
	const HSoundShader *FindSound( const char *name, bool makeDefault = true ) {
		idStr n = ( name && name[0] ) ? name : "_emptyName";
		for ( size_t i = 0; i < shaders.size(); i++ ) if ( shaders[i]->name == n ) return shaders[i];
		HSoundShader *s = new HSoundShader; s->name = n; shaders.push_back( s ); return s;
	}
};
static HDeclManager hDeclManagerImpl;
#define idSoundShader HSoundShader

struct HLight { idVec3 lightRadius; idMat3 axis; float shaderParms[MAX_ENTITY_SHADER_PARMS]; };
class HRenderWorld {
public:
	void DebugLine( const idVec4 &, const idVec3 &, const idVec3 &, const int = 0, const bool = true ) {}
	void DebugBounds( const idVec4 &, const idBounds &, const idVec3 & = vec3_origin, const int = 0 ) {}
	void UpdateLightDef( int, const HLight * ) {}
	int AddLightDef( const HLight * ) { return 0; }
};
static HRenderWorld hGameRenderWorldImpl;
static HRenderWorld *hGameRenderWorld = &hGameRenderWorldImpl;

// trace_t of CollisionModel.h with the members the code reads
struct HContact { int entityNum; int id; idVec3 point; idVec3 normal; };
typedef struct { float fraction; idVec3 endpos; idMat3 endAxis; HContact c; } trace_t;

class idClipModel {
public:
	idBounds bounds;
	idMat3 axis;
	idClipModel( void ) : axis( mat3_identity ) { bounds.Zero(); }
	idClipModel( const idTraceModel &trm ) : bounds( trm.bounds ), axis( mat3_identity ) {}
	const idBounds &GetBounds( void ) const { return bounds; }
	const idMat3 &GetAxis( void ) const { return axis; }
};

class HPhysics {
public:
	idVec3 origin; idBounds bounds; idBounds absBounds; idVec3 gravityNormal; idMat3 gravityAxis; idMat3 axis; idClipModel *clip;
	HPhysics( void ) : origin( vec3_origin ), gravityNormal( 0, 0, -1 ), gravityAxis( mat3_identity ), axis( mat3_identity ), clip( NULL ) {
		bounds.Zero(); absBounds.Zero();
	}
	const idVec3 &GetOrigin( int id = 0 ) const { return origin; }
	const idBounds &GetBounds( int id = -1 ) const { return bounds; }
	const idBounds &GetAbsBounds( int id = -1 ) const { return absBounds; }
	const idVec3 &GetGravityNormal( void ) const { return gravityNormal; }
	const idMat3 &GetGravityAxis( void ) const { return gravityAxis; }
	const idMat3 &GetAxis( int id = 0 ) const { return axis; }
	idClipModel *GetClipModel( int id = 0 ) const { return clip; }
};

struct HType { int bit; };

class idEntity {
public:
	static HType Type;
	int kinds;
	idStr name;
	int entityNumber;
	idDict spawnArgs;
	HPhysics physics;
	HPhysics *phys;
	int health;
	struct { bool takedamage; } fl;
	idEntity( void ) : kinds( 1 ), entityNumber( 0 ), phys( &physics ), health( 100 ) { fl.takedamage = true; }
	virtual ~idEntity( void ) {}
	virtual void DamageFeedback( idEntity *victim, idEntity *inflictor, int &damage ) {}
	void Damage( idEntity *inflictor, idEntity *attacker, const idVec3 &dir, const char *damageDefName, const float damageScale,
		const int location ) {
		fprintf( g_out, "DAMAGE %s", name.c_str() ); PV( dir );
		fprintf( g_out, " %s %08X %d\n", damageDefName, fb( damageScale ), location );
	}
	bool StartSoundShader( const HSoundShader *shader, const s_channelType channel, int soundShaderFlags, bool broadcast,
		int *length );
	bool IsType( const HType &t ) const { return ( kinds & t.bit ) != 0; }
	HPhysics *GetPhysics( void ) const { return phys; }
	const char *GetClassname( void ) const { return "entity"; }
	const char *GetEntityDefName( void ) const { return spawnArgs.GetString( "classname" ); }
};
HType idEntity::Type = { 1 };

class idActor : public idEntity {
public:
	static HType Type;
	idVec3 head, chest;
	bool realAim;
	idVec3 eyeOffset;
	idActor( void ) : head( vec3_origin ), chest( vec3_origin ), realAim( false ), eyeOffset( vec3_origin ) { kinds = 1 | 2; }
	idVec3 EyeOffset( void ) const { return eyeOffset; }
	idVec3 GetEyePosition( void ) const { return physics.origin + eyeOffset; }
	void RealAIAimTargets( const idVec3 &lastSightPos, idVec3 &headPos, idVec3 &chestPos );
	void GetAIAimTargets( const idVec3 &lastSightPos, idVec3 &headPos, idVec3 &chestPos ) {
		if ( realAim ) { RealAIAimTargets( lastSightPos, headPos, chestPos ); } else { headPos = head; chestPos = chest; }
	}
};
HType idActor::Type = { 2 };

class idPlayer : public idActor {
public:
	static HType Type;
	int lastSavingThrowTime;
	int calcDamage;
	idPlayer( void ) : lastSavingThrowTime( 0 ), calcDamage( 0 ) {}
	// the damage of the scenario, given to the attacker as the real CalcDamagePoints does
	void CalcDamagePoints( idEntity *inflictor, idEntity *attacker, const idDict *damageDef, const float damageScale,
		const int location, int *health, int *armor ) {
		int damage = calcDamage;
		fprintf( g_out, "CALC %d\n", damage );
		attacker->DamageFeedback( this, inflictor, damage );
		*health = damage;
		*armor = 0;
	}
};
HType idPlayer::Type = { 16 };

class idProjectile : public idEntity {
public:
	static HType Type;
	idClipModel clipModel;
	idProjectile( void ) { kinds = 1 | 4; physics.clip = &clipModel; }
	virtual ~idProjectile( void ) { fprintf( g_out, "DELETE\n" ); }
	void Create( idEntity *owner, const idVec3 &start, const idVec3 &dir ) {
		fprintf( g_out, "CREATE" ); PV( start ); PV( dir ); fprintf( g_out, "\n" );
	}
	void Launch( const idVec3 &start, const idVec3 &dir, const idVec3 &pushVelocity, const float timeSinceFire = 0.0f,
		const float launchPower = 1.0f, const float dmgPower = 1.0f ) {
		fprintf( g_out, "LAUNCH" ); PV( start ); PV( dir ); PV( pushVelocity );
		fprintf( g_out, " %08X %08X %08X\n", fb( timeSinceFire ), fb( launchPower ), fb( dmgPower ) );
	}
	static idVec3 GetVelocity( const idDict *projectile );
	static idVec3 GetGravity( const idDict *projectile );
};
HType idProjectile::Type = { 4 };

template< class type > class idEntityPtr {
public:
	type *p;
	idEntityPtr( void ) : p( NULL ) {}
	idEntityPtr &operator=( type *e ) { p = e; return *this; }
	type *GetEntity( void ) const { return p; }
};

class idThread;
class idThread {
public:
	// the driver prints the answer after the event (the Delphi event gives it after the call)
	static int returned;
	static void ReturnEntity( idEntity *ent ) { returned = ent ? 1 : 0; }
	static void ReturnInt( int i ) { returned = i; }
};

int idThread::returned = -1;

struct HDef { idStr name; idDict dict; };

class HClip {
public:
	std::vector<float> fractions;
	std::vector<int> hits;
	bool Translation( trace_t &results, const idVec3 &start, const idVec3 &end, const idClipModel *mdl, const idMat3 &trmAxis,
		int contentMask, const idEntity *passEntity ) {
		fprintf( g_out, "TRACE" ); PV( start ); PV( end );
		if ( mdl ) { PV( mdl->GetBounds()[0] ); PV( mdl->GetBounds()[1] ); } else { PV( vec3_origin ); PV( vec3_origin ); }
		PM( trmAxis );
		fprintf( g_out, " %d\n", contentMask );
		float f = 1.0f; int hit = -1;
		if ( !fractions.empty() ) { f = fractions[0]; hit = hits[0]; fractions.erase( fractions.begin() ); hits.erase( hits.begin() ); }
		memset( &results, 0, sizeof( results ) );
		results.fraction = f;
		results.endpos = start + ( end - start ) * f;
		results.c.entityNum = hit;
		return f < 1.0f;
	}
	bool TracePoint( trace_t &results, const idVec3 &start, const idVec3 &end, int contentMask, const idEntity *passEntity ) {
		return Translation( results, start, end, NULL, mat3_identity, contentMask, passEntity );
	}
	void TranslationEntities( trace_t &results, const idVec3 &start, const idVec3 &end, const idClipModel *mdl,
		const idMat3 &trmAxis, int contentMask, const idEntity *passEntity ) {
		fprintf( g_out, "TRACEENT" ); PV( start ); PV( end ); fprintf( g_out, " %d %d\n", mdl ? 1 : 0, contentMask );
		float f = 1.0f; int hit = -1;
		if ( !fractions.empty() ) { f = fractions[0]; hit = hits[0]; fractions.erase( fractions.begin() ); hits.erase( hits.begin() ); }
		memset( &results, 0, sizeof( results ) );
		results.fraction = f;
		results.endpos = start + ( end - start ) * f;
		results.c.entityNum = hit;
	}
};

class idGameLocal {
public:
	idRandom random;
	int time;
	HClip clip;
	std::vector<HDef *> defs;
	idBounds projBounds;
	idMat3 projAxis;
	idEntity *target;
	idEntity *otherAI;
	idEntity worldEntity;
	int msec;
	idGameLocal( void ) : msec( 16 ), time( 0 ), projAxis( mat3_identity ), target( NULL ), otherAI( NULL ) { projBounds.Zero(); }
	void Warning( const char *fmt, ... ) {
		va_list a; char buf[1024]; va_start( a, fmt ); vsprintf( buf, fmt, a ); va_end( a );
		fprintf( g_out, "WARNING %s\n", buf );
	}
	void Error( const char *fmt, ... ) {
		va_list a; char buf[1024]; va_start( a, fmt ); vsprintf( buf, fmt, a ); va_end( a );
		fprintf( g_out, "ERROR %s\n", buf ); fclose( g_out ); exit( 3 );
	}
	void Printf( const char *fmt, ... ) {
		va_list a; char buf[1024]; va_start( a, fmt ); vsprintf( buf, fmt, a ); va_end( a );
		idStr text( buf ); text.StripTrailingWhitespace();
		fprintf( g_out, "PRINT %s\n", text.c_str() );
	}
	const idDict *FindEntityDefDict( const char *name, bool makeDefault = true ) const {
		for ( size_t i = 0; i < defs.size(); i++ ) if ( idStr::Icmp( defs[i]->name.c_str(), name ) == 0 ) return &defs[i]->dict;
		return NULL;
	}
	bool SpawnEntityDef( const idDict &args, idEntity **ent = NULL, bool setDefaults = true ) {
		const char *classname = args.GetString( "classname" );
		for ( size_t i = 0; i < defs.size(); i++ ) if ( &defs[i]->dict == &args ) classname = defs[i]->name.c_str();
		fprintf( g_out, "SPAWN %s\n", classname );
		idProjectile *p = new idProjectile;
		p->spawnArgs = args;
		p->clipModel.bounds = projBounds;
		p->clipModel.axis = projAxis;
		*ent = p;
		return true;
	}
	idEntity *GetTraceEntity( const trace_t &trace ) const {
		if ( trace.c.entityNum == 0 ) return target;
		if ( trace.c.entityNum == 1 ) return const_cast<idEntity *>( &worldEntity );
		if ( trace.c.entityNum == 2 ) return otherAI;
		return NULL;
	}
};
static idGameLocal gameLocal;

// idEntity::StartSoundShader: the diversity is drawn (refSound.diversity is -1)
bool idEntity::StartSoundShader( const HSoundShader *shader, const s_channelType channel, int soundShaderFlags, bool broadcast,
	int *length ) {
	if ( !shader ) return false;
	gameLocal.random.RandomFloat();
	fprintf( g_out, "SOUND %s %d\n", shader->name.c_str(), channel );
	return true;
}

class HAnimator {
public:
	std::vector<idStr> names;
	std::vector<idVec3> origins;
	std::vector<idMat3> axes;
	jointHandle_t GetJointHandle( const char *name ) const {
		for ( size_t i = 0; i < names.size(); i++ ) if ( names[i] == name ) return ( jointHandle_t )i;
		return INVALID_JOINT;
	}
	bool GetJointTransform( jointHandle_t jointHandle, int currentTime, idVec3 &offset, idMat3 &axis ) {
		offset = origins[jointHandle]; axis = axes[jointHandle]; return true;
	}
};

struct HRenderEntity { float shaderParms[MAX_ENTITY_SHADER_PARMS]; };

class idAI : public idActor {
public:
	static HType Type;
	int team;
	idList<idVec3> missileLaunchOffset;
	std::vector<idStr> animNames;
	idEntityPtr<idProjectile> projectile;
	const idDict *projectileDef;
	mutable idClipModel *projectileClipModel;
	float projectileRadius;
	float projectileSpeed;
	idVec3 projectileVelocity;
	idVec3 projectileGravity;
	float projectile_height_to_distance_ratio;
	idMat3 viewAxis;
	HPhysics physicsObj;
	float current_yaw;
	idEntityPtr<idActor> enemy;
	idVec3 lastVisibleEnemyPos;
	int lastAttackTime;
	HRenderEntity renderEntity;
	jointHandle_t flashJointWorld;
	HLight worldMuzzleFlash;
	int worldMuzzleFlashHandle;
	int muzzleFlashEnd;
	int flashTime;
	HAnimator animator;
	bool AI_ENEMY_VISIBLE;
	int lastHitCheckTime;
	bool lastHitCheckResult;
	idVec3 modelOffset;
	float melee_range;
	bool AI_HIT_ENEMY;
	idStr attack;
	void DamageFeedback( idEntity *victim, idEntity *inflictor, int &damage );
	void DirectDamage( const char *meleeDefName, idEntity *ent );
	bool TestMelee( void ) const;
	bool AttackMelee( const char *meleeDefName );
	void EndAttack( void );
	void Event_AttackMelee( const char *meleeDefName );
	void Event_DirectDamage( idEntity *damageTarget, const char *damageDefName );
	void Event_MeleeAttackToJoint( const char *jointname, const char *meleeDefName );
	void Event_TestMeleeAttack( void );
	idAI( void ) : melee_range( 0 ), AI_HIT_ENEMY( false ), AI_ENEMY_VISIBLE( false ), lastHitCheckTime( 0 ), lastHitCheckResult( false ), modelOffset( vec3_origin ),
		projectileDef( NULL ), projectileClipModel( NULL ), projectileRadius( 0 ), projectileSpeed( 0 ),
		projectileVelocity( vec3_origin ), projectileGravity( vec3_origin ), projectile_height_to_distance_ratio( 1.0f ),
		viewAxis( mat3_identity ), current_yaw( 0 ), lastVisibleEnemyPos( vec3_origin ), lastAttackTime( 0 ),
		flashJointWorld( INVALID_JOINT ), worldMuzzleFlashHandle( -1 ), muzzleFlashEnd( 0 ), flashTime( 0 ), team( 0 ) {
		kinds = 1 | 2 | 8;
		phys = &physicsObj;
		memset( &renderEntity, 0, sizeof( renderEntity ) );
		memset( &worldMuzzleFlash, 0, sizeof( worldMuzzleFlash ) );
	}
	void UpdateVisuals( void ) {}
	bool GetJointWorldTransform( jointHandle_t jointHandle, int currentTime, idVec3 &offset, idMat3 &axis ) {
		offset = animator.origins[jointHandle]; axis = animator.axes[jointHandle]; return true;
	}
	void SpawnProjectile( void );
	void CreateProjectileClipModel( void ) const;
	bool GetAimDir( const idVec3 &firePos, idEntity *aimAtEnt, const idEntity *ignore, idVec3 &aimDir ) const;
	idProjectile *CreateProjectile( const idVec3 &pos, const idVec3 &dir );
	idProjectile *LaunchProjectile( const char *jointname, idEntity *target, bool clampToAttackCone );
	void GetMuzzle( const char *jointname, idVec3 &muzzle, idMat3 &axis );
	void TriggerWeaponEffects( const idVec3 &muzzle );
	void Event_LaunchMissile( const idVec3 &org, const idAngles &ang );
	void Event_CanHitEnemyFromJoint( const char *jointname );
	void Event_CanHitEnemy( void );
	void Event_CanHitEnemyFromAnim( const char *animname );
	idVec3 GetEyePosition( void ) const { return physicsObj.origin + eyeOffset; }
	int GetAnim( int channel, const char *name ) {
		for ( size_t i = 0; i < animNames.size(); i++ ) if ( animNames[i] == name ) return ( int )i + 1;
		return 0;
	}
	static bool TestTrajectory( const idVec3 &start, const idVec3 &end, float zVel, float gravity, float time, float max_height,
		const idClipModel *clip, int clipmask, const idEntity *ignore, const idEntity *targetEntity, int drawtime );
	static bool PredictTrajectory( const idVec3 &firePos, const idVec3 &target, float projectileSpeed, const idVec3 &projGravity,
		const idClipModel *clip, int clipmask, float max_height, const idEntity *ignore, const idEntity *targetEntity, int drawtime,
		idVec3 &aimDir );
};

HType idAI::Type = { 8 };

// ------------------------------------------------------------------------------------------ the REAL code

#define declManager ( &hDeclManagerImpl )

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
static idVec3 V( const std::vector<idStr> &w, size_t i ) { return idVec3( F( w[i] ), F( w[i + 1] ), F( w[i + 2] ) ); }
static idMat3 M( const std::vector<idStr> &w, size_t i ) {
	return idMat3( F( w[i] ), F( w[i + 1] ), F( w[i + 2] ), F( w[i + 3] ), F( w[i + 4] ), F( w[i + 5] ), F( w[i + 6] ), F( w[i + 7] ),
		F( w[i + 8] ) );
}
static const char *J( const idStr &s ) { return s == "-" ? "" : s.c_str(); }

int main( int argc, char **argv ) {
	if ( argc < 3 ) { printf( "usage: harness_missile <scenario> <golden>\n" ); return 2; }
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

	idAI ai;
	ai.name = "monster";
	ai.spawnArgs.Set( "classname", "monster_test" );
	idEntity entityTarget;
	// an idActor; 'targetplayer 1' makes it an idPlayer for IsType
	idPlayer actorTarget;
	actorTarget.kinds = 1 | 2;
	actorTarget.name = "actor";
	gameLocal.worldEntity.name = "world";
	idEntity *target = NULL;
	idAI otherAI;
	gameLocal.random.SetSeed( 0 );

	char buf[4096];
	while ( fgets( buf, sizeof( buf ), in ) ) {
		idStr line( buf );
		line.StripTrailingWhitespace();
		std::vector<idStr> w = Split( line );
		if ( w.empty() || w[0][0] == '#' ) continue;
		fprintf( g_out, "CMD %s\n", line.c_str() );
		const idStr &c = w[0];
		bool acted = true;
		if ( c == "seed" ) { gameLocal.random.SetSeed( atoi( w[1].c_str() ) ); acted = false; }
		else if ( c == "time" ) { gameLocal.time = atoi( w[1].c_str() ); acted = false; }
		else if ( c == "entnum" ) { ai.entityNumber = atoi( w[1].c_str() ); acted = false; }
		else if ( c == "name" ) { ai.name = w[1]; acted = false; }
		else if ( c == "yaw" ) { ai.current_yaw = F( w[1] ); acted = false; }
		else if ( c == "view" ) { ai.viewAxis = M( w, 1 ); acted = false; }
		else if ( c == "origin" ) { ai.physicsObj.origin = V( w, 1 ); acted = false; }
		else if ( c == "bounds" ) { ai.physicsObj.bounds = idBounds( V( w, 1 ), V( w, 4 ) ); acted = false; }
		else if ( c == "abs" ) { ai.physicsObj.absBounds = idBounds( V( w, 1 ), V( w, 4 ) ); acted = false; }
		else if ( c == "gravnormal" ) { ai.physicsObj.gravityNormal = V( w, 1 ); acted = false; }
		else if ( c == "gravaxis" ) { ai.physicsObj.gravityAxis = M( w, 1 ); acted = false; }
		else if ( c == "key" ) { ai.spawnArgs.Set( w[1].c_str(), w[2].c_str() ); acted = false; }
		else if ( c == "def" ) {
			HDef *d = new HDef; d->name = w[1];
			for ( size_t i = 2; i + 1 < w.size(); i += 2 ) {
				// '_' in a value stands for a space (vectors)
				idStr value = w[i + 1];
				value.Replace( "_", " " );
				d->dict.Set( w[i].c_str(), value.c_str() );
			}
			gameLocal.defs.push_back( d ); acted = false;
		}
		else if ( c == "projbounds" ) { gameLocal.projBounds = idBounds( V( w, 1 ), V( w, 4 ) ); acted = false; }
		else if ( c == "projaxis" ) { gameLocal.projAxis = M( w, 1 ); acted = false; }
		else if ( c == "joint" ) {
			ai.animator.names.push_back( w[1] ); ai.animator.origins.push_back( V( w, 2 ) ); ai.animator.axes.push_back( M( w, 5 ) );
			acted = false;
		}
		else if ( c == "trace" ) {
			gameLocal.clip.fractions.push_back( F( w[1] ) );
			gameLocal.clip.hits.push_back( w[2] == "target" ? 0 : ( w[2] == "world" ? 1 : ( w[2] == "ai" ? 2 : -1 ) ) ); acted = false;
		}
		else if ( c == "target" ) {
			target = w[1] == "entity" ? &entityTarget : ( w[1] == "actor" ? (idEntity *)&actorTarget : NULL );
			gameLocal.target = target; acted = false;
		}
		else if ( c == "targetabs" ) {
			entityTarget.physics.absBounds = idBounds( V( w, 1 ), V( w, 4 ) );
			actorTarget.physics.absBounds = idBounds( V( w, 1 ), V( w, 4 ) ); acted = false;
		}
		else if ( c == "targetaim" ) { actorTarget.head = V( w, 1 ); actorTarget.chest = V( w, 4 ); acted = false; }
		else if ( c == "targetorigin" ) { actorTarget.physics.origin = V( w, 1 ); acted = false; }
		else if ( c == "targeteye" ) {
			actorTarget.realAim = true; actorTarget.eyeOffset = V( w, 1 ); actorTarget.physics.bounds = idBounds( V( w, 4 ), V( w, 7 ) );
			acted = false;
		}
		else if ( c == "enemy" ) {
			ai.enemy = atoi( w[1].c_str() ) != 0 ? &actorTarget : (idActor *)NULL; ai.lastVisibleEnemyPos = V( w, 2 ); acted = false;
		}
		else if ( c == "modeloffset" ) { ai.modelOffset = V( w, 1 ); acted = false; }
		else if ( c == "canhit" ) {
			idThread::returned = -1;
			ai.AI_ENEMY_VISIBLE = atoi( w[2].c_str() ) != 0;
			ai.Event_CanHitEnemyFromJoint( w[1].c_str() );
			fprintf( g_out, "RETURN %d\n", idThread::returned );
		}
		else if ( c == "team" ) { ai.team = atoi( w[1].c_str() ); acted = false; }
		else if ( c == "aieye" ) { ai.eyeOffset = V( w, 1 ); acted = false; }
		else if ( c == "other" ) { otherAI.team = atoi( w[1].c_str() ); gameLocal.otherAI = &otherAI; acted = false; }
		else if ( c == "anim" ) {
			// the number 0 is no animation
			if ( ai.missileLaunchOffset.Num() == 0 ) { ai.missileLaunchOffset.Append( vec3_origin ); }
			ai.animNames.push_back( w[1] ); ai.missileLaunchOffset.Append( V( w, 2 ) ); acted = false;
		}
		else if ( c == "canhitenemy" ) {
			idThread::returned = -1;
			ai.AI_ENEMY_VISIBLE = atoi( w[1].c_str() ) != 0;
			ai.Event_CanHitEnemy();
			fprintf( g_out, "RETURN %d\n", idThread::returned );
		}
		else if ( c == "canhitanim" ) {
			idThread::returned = -1;
			ai.AI_ENEMY_VISIBLE = atoi( w[2].c_str() ) != 0;
			ai.Event_CanHitEnemyFromAnim( w[1].c_str() );
			fprintf( g_out, "RETURN %d\n", idThread::returned );
		}
		else if ( c == "spawn" ) {
			// the key of idAI::Spawn read before the projectile
			ai.spawnArgs.GetFloat( "projectile_height_to_distance_ratio", "1", ai.projectile_height_to_distance_ratio );
			ai.SpawnProjectile();
			fprintf( g_out, "MEASURE %08X %08X", fb( ai.projectileRadius ), fb( ai.projectileSpeed ) ); PV( ai.projectileGravity );
			fprintf( g_out, "\n" );
		}
		else if ( c == "launch" ) {
			idProjectile *p = ai.LaunchProjectile( J( w[1] ), target, atoi( w[2].c_str() ) != 0 );
			fprintf( g_out, "RESULT %d\n", p ? 1 : 0 );
		}
		else if ( c == "aim" ) {
			idVec3 dir;
			bool r = ai.GetAimDir( V( w, 1 ), target, &ai, dir );
			fprintf( g_out, "AIM %d", r ? 1 : 0 ); PV( dir ); fprintf( g_out, "\n" );
		}
		else if ( c == "missile" ) {
			idThread::returned = -1;
			ai.Event_LaunchMissile( V( w, 1 ), idAngles( F( w[4] ), F( w[5] ), F( w[6] ) ) );
			fprintf( g_out, "RETURN %d\n", idThread::returned );
		}
		else if ( c == "muzzle" ) {
			idVec3 muzzle = vec3_origin; idMat3 axis = mat3_identity;
			ai.GetMuzzle( J( w[1] ), muzzle, axis );
			fprintf( g_out, "MUZZLE" ); PV( muzzle ); fprintf( g_out, "\n" );
		}
		else if ( c == "ballistics" ) {
			ballistics_t bal[2];
			int n = Ballistics( V( w, 1 ), V( w, 4 ), F( w[7] ), F( w[8] ), bal );
			fprintf( g_out, "BAL %d", n );
			for ( int i = 0; i < n; i++ ) fprintf( g_out, " %08X %08X", fb( bal[i].angle ), fb( bal[i].time ) );
			fprintf( g_out, "\n" );
		}
		else if ( c == "melee" ) { ai.melee_range = F( w[1] ); acted = false; }
		else if ( c == "meleeenemy" ) {
			ai.enemy = w[1] == "actor" ? (idActor *)&actorTarget : (idActor *)NULL;
			target = ai.enemy.GetEntity(); gameLocal.target = target; acted = false;
		}
		else if ( c == "targetplayer" ) { actorTarget.kinds = atoi( w[1].c_str() ) != 0 ? ( 1 | 2 | 16 ) : ( 1 | 2 ); acted = false; }
		else if ( c == "victim" ) {
			actorTarget.health = atoi( w[1].c_str() ); actorTarget.fl.takedamage = atoi( w[2].c_str() ) != 0; acted = false;
		}
		else if ( c == "calc" ) { actorTarget.calcDamage = atoi( w[1].c_str() ); acted = false; }
		else if ( c == "savingthrow" ) { actorTarget.lastSavingThrowTime = atoi( w[1].c_str() ); acted = false; }
		else if ( c == "skill" ) { g_skill.value = atoi( w[1].c_str() ); acted = false; }
		else if ( c == "attackname" ) { ai.attack = w[1]; acted = false; }
		else if ( c == "testmelee" || c == "attackmelee" || c == "directdamage" || c == "meleejoint" ) {
			idThread::returned = -1;
			if ( c == "testmelee" ) {
				ai.Event_TestMeleeAttack();
			} else if ( c == "attackmelee" ) {
				ai.Event_AttackMelee( w[1].c_str() );
			} else if ( c == "directdamage" ) {
				ai.Event_DirectDamage( w[2] == "world" ? &gameLocal.worldEntity : (idEntity *)&actorTarget, w[1].c_str() );
			} else {
				ai.Event_MeleeAttackToJoint( w[1].c_str(), w[2].c_str() );
			}
			fprintf( g_out, "RETURN %d\n", idThread::returned );
			fprintf( g_out, "STATE %d %d %d %s\n", ai.AI_HIT_ENEMY ? 1 : 0, ai.lastAttackTime, actorTarget.lastSavingThrowTime,
				ai.attack.Length() ? ai.attack.c_str() : "-" );
		}
		else if ( c == "feedback" ) {
			idEntity *victim = w[1] == "self" ? (idEntity *)&ai : ( w[1] == "enemy" ? (idEntity *)&actorTarget : &entityTarget );
			// never deleted: the destructor of a projectile writes DELETE
			static idProjectile *projectileInflictor = new idProjectile;
			idEntity *inflictor = w[2] == "projectile" ? (idEntity *)projectileInflictor : &entityTarget;
			int damage = atoi( w[3].c_str() );
			ai.DamageFeedback( victim, inflictor, damage );
			fprintf( g_out, "FEEDBACK %d %d\n", damage, ai.AI_HIT_ENEMY ? 1 : 0 );
		}
		else { fprintf( g_out, "ERROR unknown command %s\n", c.c_str() ); acted = false; }
		if ( acted ) {
			if ( c == "launch" || c == "missile" ) {
				fprintf( g_out, "FLASH %08X %08X\n", fb( ai.renderEntity.shaderParms[SHADERPARM_TIMEOFFSET] ),
					fb( ai.renderEntity.shaderParms[SHADERPARM_DIVERSITY] ) );
			}
			fprintf( g_out, "RANDOM %d\n", gameLocal.random.GetSeed() );
		}
	}
	fclose( g_out );
	fclose( in );
	return 0;
}
