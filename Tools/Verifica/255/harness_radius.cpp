// Issue #255 (Doom 3, the combat of the actors): driver of the parity harness of the damage and of the splash damage. Written for this
// repository (GPL v2 or later). It is linked with the REAL idlib, the REAL neo\cm (built as in Tools\Verifica\108), the REAL Clip.h
// and Clip.cpp (as in Build-Harness-Clip.ps1) and with the REAL game code that Build-Harness-Radius.ps1 cuts out of
// Reference\doom3\neo at build time and puts where the @@...@@ markers are (nothing of Doom 3 is stored in the repository):
//   game\Entity.cpp       idEntity::CanDamage, idEntity::DamageFeedback, idEntity::Damage, idEntity::Pain
//   game\Actor.cpp        idActor::Damage, idActor::Pain, idActor::GetDamageForLocation, idActor::GetDamageGroup,
//                         idActor::SetupDamageGroups and the lines of idActor::SetupHead that choose the damage joint
//   game\AFEntity.cpp     idAFAttachment::Damage
//   game\Game_local.cpp   idGameLocal::GetTraceEntity, RadiusDamage, RadiusPush, RadiusPushClipModel
// The entities are fakes with the members the real code uses; the class of a scenario entity derives from the real one and writes
// the virtual calls (Damage, Pain, Killed, DamageFeedback, ApplyImpulse, Gib) before or after the real body runs. The render world
// finds nothing (no ModelTrace, no FastWorldTrace). The world is the collision model "worldMap" of Tests\Data\Collision\Doom3\room.map.
//
// Usage: harness_radius.exe <scenario.scn> <golden.txt>   (HARNESS_MAPDIR: the folder of room.map)
//
// SCENARIO (one command per line, '#' and empty lines skipped, every command echoed as "CMD <line>"); numbers are decimal:
//   init                                      idClip::Init
//   world <n>                                 a plain entity of that number is gameLocal.world (not in the clip)
//   def <name> [<key> <value>]...             an entityDef (its dict)
//   ent <n> entity|actor|attachment|soulcube  an entity of that class, takes no damage, health 0
//   key <n> <key> <value>                     a spawn argument
//   health <n> <h> | takedamage <n> 0|1 | bindmaster <n> <master|->
//   body <n> <body> <joint>                   the body and the joint of an attachment
//   pain <n> <delay ms> <threshold> <allow 0|1> <painTime> <prefix|->   the pain state of an actor
//   finalboss <n> 0|1 | anim <n> <name>       finalBoss; an animation the actor has
//   box <n> x0 y0 z0 x1 y1 z1                 a box clip model (CONTENTS_BODY, id 0) in the static physics of the entity
//   origin <n> x y z                          the origin of the physics (the clip model is linked there)
//   time <ms>                                 gameLocal.time
//   damage <n> <inflictor|-> <attacker|-> dx dy dz <def> <scale> <location>   ent->Damage
//   radius ox oy oz <inflictor|-> <attacker|-> <ignoreDamage|-> <ignorePush|-> <def> <power>   gameLocal.RadiusDamage
//   candamage <n> ox oy oz                    ent->CanDamage
//   state <n>                                 health, and for an actor painAnim and pain_debounce_time
//   key2 <n> <word> <word|-> <value words>    a spawn argument whose key has a space ('-': nothing after it)
//   joints <n> <count>                        animator.NumJoints of an actor
//   jointlist <n> <i,j,k|-> <names words>     animator.GetJointList( names ) of an actor answers those joints
//   setupdamage <n>                           idActor::SetupDamageGroups, then the group and the scale of every joint
//   location <n> <damage> <location>          GetDamageForLocation and GetDamageGroup
//   headjoint <n> <joint>                     the damage joint that SetupHead gives the head for that head_joint
// GOLDEN (floats as their bits, %08X; an entity is its number, '-' for none):
//   DAMAGE n inflictor attacker dir(3) def scale location | FEEDBACK attacker victim inflictor damage
//   PAIN n inflictor attacker damage dir(3) location ret | KILLED n inflictor attacker damage dir(3) location
//   IMPULSE n id point(3) impulse(3) | GIB n def | CANDAMAGE n ret point(3) | STATE n health [painAnim debounce]
//   GROUPS n groups scales | GROUP n joint group|- scale | LOCATION n damage location result group|- | HEADJOINT n joint result
//   WARNING text | ERROR text
#include "../idlib/precompiled.h"
#pragma hdrstop
#define private public
#include "../cm/CollisionModel_local.h"
#undef private
#include "../idlib/math/Simd_Generic.h"
#include <direct.h>

extern idCollisionModelManagerLocal collisionModelManagerLocal;
static idCollisionModelManagerLocal &cm = collisionModelManagerLocal;
static FILE *g_golden;

#define ENTITYNUM_BITS 12
#define MAX_GENTITIES ( 1 << ENTITYNUM_BITS )
#define ENTITYNUM_NONE ( MAX_GENTITIES - 1 )
#define ENTITYNUM_WORLD ( MAX_GENTITIES - 2 )
#define MAX_CLIENTS 32
#define SIG_TOUCH 1
#define mat3_default mat3_identity
#define INVALID_JOINT ( (jointHandle_t) -1 )
#define TH_PHYSICS 2
#define SND_CHANNEL_VOICE 1
#define MASK_SOLID ( CONTENTS_SOLID )
typedef int jointHandle_t;
class idSaveGame;
class idRestoreGame;
struct idEventDef { int x; };
idEventDef EV_Touch;
class idMaterial;
class idClipModel;
class idEntity;
class idPhysics_Static;
class idClip;
struct modelTrace_s { float fraction; idVec3 point; idVec3 normal; const idMaterial *material; int jointNumber; };
typedef struct modelTrace_s modelTrace_t;
struct renderEntity_s { idBounds bounds; };
typedef struct renderEntity_s renderEntity_t;
class idRenderWorldHarness {
public:
	const renderEntity_t *GetRenderEntity( int ) const { return NULL; }
	bool ModelTrace( modelTrace_t &, int, const idVec3 &, const idVec3 &, float ) const { return false; }
	bool FastWorldTrace( modelTrace_t &, const idVec3 &, const idVec3 & ) const { return false; }
};
static idRenderWorldHarness harnessRenderWorldImpl;
static idRenderWorldHarness *harnessRenderWorld = &harnessRenderWorldImpl;
class idCVarHarness { public: bool GetBool( void ) const { return false; } };
static idCVarHarness g_debugDamage;

@@CLIP_H@@

class idPhysics_Static {
public:
	idEntity *self;
	idClipModel *clipModel;
	struct { idVec3 origin; idMat3 axis; } current;
	idPhysics_Static() : self( NULL ), clipModel( NULL ) { current.origin.Zero(); current.axis.Identity(); }
	idClipModel *GetClipModel( int id = 0 ) const;
	int GetNumClipModels( void ) const;
	const idBounds &GetAbsBounds( int id = -1 ) const;
	const idVec3 &GetOrigin( int id = 0 ) const { return current.origin; }
	const idMat3 &GetAxis( int id = 0 ) const { return current.axis; }
	int ClipContents( const idClipModel *model ) const;
	void SetClipModel( idClipModel *model, float density, int id = 0, bool freeOld = true );
	void LinkClip( void );
};

class idTypeInfo {
public:
	const char *name;
	const idTypeInfo *super;
	bool IsType( const idTypeInfo &t ) const { for ( const idTypeInfo *p = this; p; p = p->super ) { if ( p == &t ) return true; } return false; }
};

class idEntity {
public:
	static idTypeInfo Type;
	const idTypeInfo *type;
	int entityNumber;
	idStr name;
	idDict spawnArgs;
	int health;
	struct { bool takedamage; bool hidden; } fl;
	idPhysics_Static physics;
	idEntity *bindMaster;
	idEntity() : type( &Type ), entityNumber( 0 ), health( 0 ), bindMaster( NULL ) { fl.takedamage = false; fl.hidden = false; physics.self = this; }
	virtual ~idEntity() {}
	bool IsType( const idTypeInfo &t ) const { return type->IsType( t ); }
	idPhysics_Static *GetPhysics( void ) const { return const_cast<idPhysics_Static *>( &physics ); }
	idEntity *GetBindMaster( void ) const { return bindMaster; }
	const char *GetName( void ) const { return name.c_str(); }
	bool RespondsTo( const idEventDef & ) const { return false; }
	bool CanDamage( const idVec3 &origin, idVec3 &damagePoint ) const;
	virtual void DamageFeedback( idEntity *victim, idEntity *inflictor, int &damage );
	virtual void Damage( idEntity *inflictor, idEntity *attacker, const idVec3 &dir, const char *damageDefName, const float damageScale, const int location );
	virtual bool Pain( idEntity *inflictor, idEntity *attacker, int damage, const idVec3 &dir, int location );
	virtual void Killed( idEntity *inflictor, idEntity *attacker, int damage, const idVec3 &dir, int location ) {}
	virtual void ApplyImpulse( idEntity *ent, int id, const idVec3 &point, const idVec3 &impulse ) {}
	void BecomeActive( int ) {}
	bool StartSound( const char *, int, int, bool, int * ) { return true; }
};
idTypeInfo idEntity::Type = { "idEntity", NULL };

class idHarnessAF { public: bool IsLoaded( void ) const { return false; } void Rest( void ) {} };
class idHarnessAnimator {
public:
	idStrList anims;
	int numJoints;
	idStrList listNames;
	idStrList listJoints;
	idHarnessAnimator() : numJoints( 0 ) {}
	bool HasAnim( const char *name ) const { return anims.FindIndex( idStr( name ) ) >= 0; }
	const char *GetJointName( jointHandle_t ) const { return ""; }
	int NumJoints( void ) const { return numJoints; }
	// the answer of the scenario (jointlist): the joints of a list of names, in the order given
	void GetJointList( const char *jointnames, idList<jointHandle_t> &jointList ) const {
		jointList.Clear();
		int i = listNames.FindIndex( idStr( jointnames ) );
		if ( i < 0 || listJoints[i] == "-" ) return;
		idStr s = listJoints[i];
		const char *p = s.c_str();
		while ( *p ) { jointList.Append( (jointHandle_t) atoi( p ) ); while ( *p && *p != ',' ) p++; if ( *p ) p++; }
	}
};

class idActor : public idEntity {
public:
	static idTypeInfo Type;
	int pain_debounce_time;
	int pain_delay;
	int pain_threshold;
	idStrList damageGroups;
	idList<float> damageScale;
	idStr animPrefix;
	idStr painAnim;
	bool allowPain;
	bool finalBoss;
	int painTime;
	idHarnessAF af;
	idHarnessAnimator animator;
	idActor() : pain_debounce_time( 0 ), pain_delay( 0 ), pain_threshold( 0 ), allowPain( false ), finalBoss( false ), painTime( 0 ) { type = &Type; }
	virtual void Damage( idEntity *inflictor, idEntity *attacker, const idVec3 &dir, const char *damageDefName, const float damageScale, const int location );
	virtual bool Pain( idEntity *inflictor, idEntity *attacker, int damage, const idVec3 &dir, int location );
	int GetDamageForLocation( int damage, int location );
	const char *GetDamageGroup( int location );
	void SetupDamageGroups( void );
	jointHandle_t HeadDamageJoint( jointHandle_t joint );
	virtual void Gib( const idVec3 &dir, const char *damageDefName ) {}
};
idTypeInfo idActor::Type = { "idActor", &idEntity::Type };

// the damage joint of the head: the REAL lines of idActor::SetupHead
jointHandle_t idActor::HeadDamageJoint( jointHandle_t joint ) {
	jointHandle_t damageJoint;
	int i;
@@HEAD_DAMAGE_JOINT@@
	return damageJoint;
}

class idAFAttachment : public idEntity {
public:
	static idTypeInfo Type;
	idEntity *body;
	int attachJoint;
	idAFAttachment() : body( NULL ), attachJoint( INVALID_JOINT ) { type = &Type; }
	idEntity *GetBody( void ) const { return body; }
	virtual void Damage( idEntity *inflictor, idEntity *attacker, const idVec3 &dir, const char *damageDefName, const float damageScale, const int location );
};
idTypeInfo idAFAttachment::Type = { "idAFAttachment", &idEntity::Type };

class idProjectile : public idEntity { public: static idTypeInfo Type; };
idTypeInfo idProjectile::Type = { "idProjectile", &idEntity::Type };
class idSoulCubeMissile : public idProjectile { public: static idTypeInfo Type; };
idTypeInfo idSoulCubeMissile::Type = { "idSoulCubeMissile", &idProjectile::Type };
class idPlayer : public idActor { public: static idTypeInfo Type; };
idTypeInfo idPlayer::Type = { "idPlayer", &idActor::Type };

class idGameLocal {
public:
	idClip clip;
	idEntity *entities[ MAX_GENTITIES ];
	idEntity *world;
	int time;
	bool isMultiplayer;
	idStrList defNames;
	idList<idDict *> defs;
	const idDict *FindEntityDefDict( const char *name, bool makeDefault = true ) const {
		int i = defNames.FindIndex( idStr( name ) );
		return i < 0 ? NULL : defs[i];
	}
	void Printf( const char *fmt, ... );
	void Warning( const char *fmt, ... );
	void Error( const char *fmt, ... );
	idEntity *GetTraceEntity( const trace_t &trace ) const;
	void RadiusDamage( const idVec3 &origin, idEntity *inflictor, idEntity *attacker, idEntity *ignoreDamage, idEntity *ignorePush, const char *damageDefName, float dmgPower = 1.0f );
	void RadiusPush( const idVec3 &origin, const float radius, const float push, const idEntity *inflictor, const idEntity *ignore, float inflictorScale, const bool quake );
	void RadiusPushClipModel( const idVec3 &origin, const float push, const idClipModel *clipModel );
};
static idGameLocal gameLocal;

static const char *trimNl( char *s ) { int n = (int) strlen( s ); while ( n > 0 && s[n - 1] == 10 ) s[--n] = 0; return s; }
void idGameLocal::Printf( const char *fmt, ... ) { char b[1024]; va_list a; va_start( a, fmt ); vsprintf( b, fmt, a ); va_end( a ); fprintf( g_golden, "PRINT %s\n", trimNl( b ) ); }
void idGameLocal::Warning( const char *fmt, ... ) { char b[1024]; va_list a; va_start( a, fmt ); vsprintf( b, fmt, a ); va_end( a ); fprintf( g_golden, "WARNING %s\n", trimNl( b ) ); }
void idGameLocal::Error( const char *fmt, ... ) { char b[1024]; va_list a; va_start( a, fmt ); vsprintf( b, fmt, a ); va_end( a ); fprintf( g_golden, "ERROR %s\n", trimNl( b ) ); fclose( g_golden ); exit( 4 ); }

// the REAL Clip.cpp
@@CLIP_REAL@@

// the REAL bodies of the static physics, of the entities and of the game
@@BODIES@@

// ------------------------------------------------------------------------------------------ the classes of the scenarios

static void F( float f ) { unsigned int u; memcpy( &u, &f, 4 ); fprintf( g_golden, " %08X", u ); }
static void V( const idVec3 &v ) { F( v.x ); F( v.y ); F( v.z ); }
static void E( const idEntity *e ) { if ( e ) fprintf( g_golden, " %d", e->entityNumber ); else fprintf( g_golden, " -" ); }

static void PrintDamage( idEntity *self, idEntity *inflictor, idEntity *attacker, const idVec3 &dir, const char *def, float scale, int location ) {
	fprintf( g_golden, "DAMAGE %d", self->entityNumber ); E( inflictor ); E( attacker ); V( dir ); fprintf( g_golden, " %s", def ); F( scale ); fprintf( g_golden, " %d\n", location );
}
static void PrintPain( const char *what, idEntity *self, idEntity *inflictor, idEntity *attacker, int damage, const idVec3 &dir, int location ) {
	fprintf( g_golden, "%s %d", what, self->entityNumber ); E( inflictor ); E( attacker ); fprintf( g_golden, " %d", damage ); V( dir ); fprintf( g_golden, " %d", location );
}

#define HARNESS_HOOKS( base ) \
	virtual void DamageFeedback( idEntity *victim, idEntity *inflictor, int &damage ) { \
		fprintf( g_golden, "FEEDBACK %d", entityNumber ); E( victim ); E( inflictor ); fprintf( g_golden, " %d\n", damage ); base::DamageFeedback( victim, inflictor, damage ); } \
	virtual void Damage( idEntity *inflictor, idEntity *attacker, const idVec3 &dir, const char *def, const float scale, const int location ) { \
		PrintDamage( this, inflictor, attacker, dir, def, scale, location ); base::Damage( inflictor, attacker, dir, def, scale, location ); } \
	virtual bool Pain( idEntity *inflictor, idEntity *attacker, int damage, const idVec3 &dir, int location ) { \
		bool r = base::Pain( inflictor, attacker, damage, dir, location ); PrintPain( "PAIN", this, inflictor, attacker, damage, dir, location ); fprintf( g_golden, " %d\n", r ? 1 : 0 ); return r; } \
	virtual void Killed( idEntity *inflictor, idEntity *attacker, int damage, const idVec3 &dir, int location ) { \
		PrintPain( "KILLED", this, inflictor, attacker, damage, dir, location ); fprintf( g_golden, "\n" ); } \
	virtual void ApplyImpulse( idEntity *ent, int id, const idVec3 &point, const idVec3 &impulse ) { \
		fprintf( g_golden, "IMPULSE %d %d", entityNumber, id ); V( point ); V( impulse ); fprintf( g_golden, "\n" ); }

class hEntity : public idEntity { public: HARNESS_HOOKS( idEntity ) };
class hActor : public idActor { public: HARNESS_HOOKS( idActor )
	virtual void Gib( const idVec3 &dir, const char *damageDefName ) { fprintf( g_golden, "GIB %d %s\n", entityNumber, damageDefName ); } };
class hAttachment : public idAFAttachment { public: HARNESS_HOOKS( idAFAttachment ) };
class hSoulCube : public idSoulCubeMissile { public: HARNESS_HOOKS( idEntity ) hSoulCube() { type = &idSoulCubeMissile::Type; } };

// ------------------------------------------------------------------------------------------ the driver

static char tok[ 64 ][ 128 ];
static int ntok = 0;

static float Wf( size_t i ) { return (float) atof( tok[i] ); }
static int Wi( size_t i ) { return atoi( tok[i] ); }
static idVec3 Wv( size_t i ) { return idVec3( Wf( i ), Wf( i + 1 ), Wf( i + 2 ) ); }
static idEntity *Ent( size_t i ) { return strcmp( tok[i], "-" ) == 0 ? NULL : gameLocal.entities[ Wi( i ) ]; }

static void Run( const idStr &cmd ) {
	if ( cmd == "init" ) { gameLocal.clip.Init(); return; }
	if ( cmd == "world" ) {
		idEntity *e = new hEntity();
		e->entityNumber = Wi( 1 );
		gameLocal.entities[ e->entityNumber ] = e;
		gameLocal.world = e;
		return;
	}
	if ( cmd == "def" ) {
		idDict *d = new idDict();
		for ( int i = 2; i + 1 < ntok; i += 2 ) d->Set( tok[i], tok[i + 1] );
		gameLocal.defNames.Append( tok[1] );
		gameLocal.defs.Append( d );
		return;
	}
	if ( cmd == "ent" ) {
		idEntity *e;
		if ( strcmp( tok[2], "actor" ) == 0 ) e = new hActor();
		else if ( strcmp( tok[2], "attachment" ) == 0 ) e = new hAttachment();
		else if ( strcmp( tok[2], "soulcube" ) == 0 ) e = new hSoulCube();
		else e = new hEntity();
		e->entityNumber = Wi( 1 );
		e->name = va( "ent%d", e->entityNumber );
		gameLocal.entities[ e->entityNumber ] = e;
		return;
	}
	if ( cmd == "key" ) { Ent( 1 )->spawnArgs.Set( tok[2], tok[3] ); return; }
	if ( cmd == "key2" ) {
		// a key of two words ('-' for an empty second word) and a value of the remaining words
		idStr k = tok[2]; k += " "; if ( strcmp( tok[3], "-" ) != 0 ) k += tok[3];
		idStr v; for ( int i = 4; i < ntok; i++ ) { if ( i > 4 ) v += " "; v += tok[i]; }
		Ent( 1 )->spawnArgs.Set( k, v );
		return;
	}
	if ( cmd == "joints" ) { static_cast<idActor *>( Ent( 1 ) )->animator.numJoints = Wi( 2 ); return; }
	if ( cmd == "jointlist" ) {
		idActor *a = static_cast<idActor *>( Ent( 1 ) );
		idStr v; for ( int i = 3; i < ntok; i++ ) { if ( i > 3 ) v += " "; v += tok[i]; }
		a->animator.listNames.Append( v );
		a->animator.listJoints.Append( tok[2] );
		return;
	}
	if ( cmd == "setupdamage" ) {
		idActor *a = static_cast<idActor *>( Ent( 1 ) );
		a->SetupDamageGroups();
		fprintf( g_golden, "GROUPS %d %d %d\n", a->entityNumber, a->damageGroups.Num(), a->damageScale.Num() );
		for ( int i = 0; i < a->damageScale.Num(); i++ ) {
			fprintf( g_golden, "GROUP %d %d %s", a->entityNumber, i, a->damageGroups[i].Length() ? a->damageGroups[i].c_str() : "-" );
			F( a->damageScale[i] ); fprintf( g_golden, "\n" );
		}
		return;
	}
	if ( cmd == "location" ) {
		idActor *a = static_cast<idActor *>( Ent( 1 ) );
		const char *g = a->GetDamageGroup( Wi( 3 ) );
		fprintf( g_golden, "LOCATION %d %d %d %d %s\n", a->entityNumber, Wi( 2 ), Wi( 3 ), a->GetDamageForLocation( Wi( 2 ), Wi( 3 ) ), g[0] ? g : "-" );
		return;
	}
	if ( cmd == "headjoint" ) {
		idActor *a = static_cast<idActor *>( Ent( 1 ) );
		fprintf( g_golden, "HEADJOINT %d %d %d\n", a->entityNumber, Wi( 2 ), (int) a->HeadDamageJoint( (jointHandle_t) Wi( 2 ) ) );
		return;
	}
	if ( cmd == "health" ) { Ent( 1 )->health = Wi( 2 ); return; }
	if ( cmd == "takedamage" ) { Ent( 1 )->fl.takedamage = Wi( 2 ) != 0; return; }
	if ( cmd == "bindmaster" ) { Ent( 1 )->bindMaster = Ent( 2 ); return; }
	if ( cmd == "body" ) { idAFAttachment *a = static_cast<idAFAttachment *>( Ent( 1 ) ); a->body = Ent( 2 ); a->attachJoint = Wi( 3 ); return; }
	if ( cmd == "pain" ) {
		idActor *a = static_cast<idActor *>( Ent( 1 ) );
		a->pain_delay = Wi( 2 ); a->pain_threshold = Wi( 3 ); a->allowPain = Wi( 4 ) != 0; a->painTime = Wi( 5 );
		a->animPrefix = strcmp( tok[6], "-" ) == 0 ? "" : tok[6];
		return;
	}
	if ( cmd == "finalboss" ) { static_cast<idActor *>( Ent( 1 ) )->finalBoss = Wi( 2 ) != 0; return; }
	if ( cmd == "anim" ) { static_cast<idActor *>( Ent( 1 ) )->animator.anims.Append( tok[2] ); return; }
	if ( cmd == "box" ) {
		idTraceModel t;
		t.SetupBox( idBounds( Wv( 2 ), Wv( 5 ) ) );
		idClipModel *m = new idClipModel( t );
		m->SetContents( CONTENTS_BODY );
		Ent( 1 )->physics.SetClipModel( m, 1.0f, 0, false );
		return;
	}
	if ( cmd == "origin" ) {
		idPhysics_Static &p = Ent( 1 )->physics;
		p.current.origin = Wv( 2 );
		if ( p.clipModel ) { p.clipModel->Unlink(); p.LinkClip(); }
		return;
	}
	if ( cmd == "time" ) { gameLocal.time = Wi( 1 ); return; }
	if ( cmd == "damage" ) { Ent( 1 )->Damage( Ent( 2 ), Ent( 3 ), Wv( 4 ), tok[7], Wf( 8 ), Wi( 9 ) ); return; }
	if ( cmd == "radius" ) { gameLocal.RadiusDamage( Wv( 1 ), Ent( 4 ), Ent( 5 ), Ent( 6 ), Ent( 7 ), tok[8], Wf( 9 ) ); return; }
	if ( cmd == "candamage" ) {
		idVec3 p( 0, 0, 0 );
		bool r = Ent( 1 )->CanDamage( Wv( 2 ), p );
		fprintf( g_golden, "CANDAMAGE %d %d", Wi( 1 ), r ? 1 : 0 ); V( p ); fprintf( g_golden, "\n" );
		return;
	}
	if ( cmd == "state" ) {
		idEntity *e = Ent( 1 );
		fprintf( g_golden, "STATE %d %d", e->entityNumber, e->health );
		if ( e->IsType( idActor::Type ) ) {
			idActor *a = static_cast<idActor *>( e );
			fprintf( g_golden, " %s %d", a->painAnim.Length() ? a->painAnim.c_str() : "-", a->pain_debounce_time );
		}
		fprintf( g_golden, "\n" );
		return;
	}
	fprintf( g_golden, "UNKNOWN %s\n", cmd.c_str() );
}

int main( int argc, char **argv ) {
	if ( argc < 3 ) { fprintf( stderr, "usage: harness_radius <scenario> <golden>\n" ); return 1; }
	static idSIMD_Generic generic;
	SIMDProcessor = &generic;
	Swap_Init();
	idMath::Init();
	idStr::InitMemory();
	idDict::Init();
	idLib::sys = sys;
	idLib::common = common;
	idLib::fileSystem = fileSystem;

	char scnPath[1024], goldenPath[1024];
	_fullpath( scnPath, argv[1], sizeof( scnPath ) );
	_fullpath( goldenPath, argv[2], sizeof( goldenPath ) );
	char *harnessDir = getenv( "HARNESS_MAPDIR" );
	if ( !harnessDir || chdir( harnessDir ) != 0 ) { fprintf( stderr, "HARNESS_MAPDIR is not set\n" ); return 1; }
	idMapFile map;
	if ( !map.Parse( "room.map", false, true ) ) { fprintf( stderr, "cannot read room.map\n" ); return 1; }
	cm.LoadMap( &map );

	for ( int i = 0; i < MAX_GENTITIES; i++ ) gameLocal.entities[i] = NULL;
	gameLocal.world = NULL;
	gameLocal.time = 0;
	gameLocal.isMultiplayer = false;
	g_golden = fopen( goldenPath, "wb" );
	if ( !g_golden ) return 1;
	FILE *scn = fopen( scnPath, "rb" );
	if ( !scn ) return 1;
	char line[2048];
	while ( fgets( line, sizeof( line ), scn ) ) {
		int n = (int) strlen( line );
		while ( n > 0 && ( line[n - 1] == 10 || line[n - 1] == 13 ) ) line[--n] = 0;
		if ( n == 0 || line[0] == 35 ) continue;
		fprintf( g_golden, "CMD %s\n", line );
		ntok = 0;
		for ( char *t = strtok( line, " " ); t && ntok < 64; t = strtok( NULL, " " ) ) { strcpy( tok[ ntok++ ], t ); }
		Run( idStr( tok[0] ) );
	}
	fclose( scn );
	fclose( g_golden );
	return 0;
}
