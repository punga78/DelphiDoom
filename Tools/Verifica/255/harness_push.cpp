// Issue #255 (Doom 3, the geometric push): driver of the parity harness of idPush. Written for this repository (GPL v2 or later).
// It is linked with the REAL idlib (built as in Tools\Verifica\108) and with the REAL game code that Build-Harness-Push.ps1
// cuts out of Reference\doom3\neo at build time and puts where the @@...@@ markers are (nothing of Doom 3 is stored in the
// repository):
//   game\Game_local.h      GENTITYNUM_BITS, MAX_GENTITIES
//   game\physics\Clip.h    CLIPMODEL_ID_TO_JOINT_HANDLE
//   game\physics\Push.h    the PUSHFL_ defines and the class idPush (NEW_PUSH stays commented out)
//   game\physics\Push.cpp  the whole file after its includes (the NEW_PUSH part goes with the preprocessor)
// The entities, their physics, the clip model of the pusher and the clip are fakes: the traces answer from queues, every call
// that idPush makes is written with its arguments, so that the order of the calls is compared too.
//
// Usage: harness_push.exe <scenario.scn> <golden.txt>
//
// SCENARIO (one command per line, '#' lines and empty lines skipped, every command echoed as "CMD <line>"). Entity 0 is the
// pusher; "entity <id> <kind>" makes another one (ids 1..15; kinds: entity actor player moveable projectile af moveableitem):
//   origin|axis <id> v(3)|m(9) | mask|contents <id> n | mass <id> f | pushable|actorphys|noclip|gib|activeaf <id> 0|1
//   ground <id> <entityNum> <clipId>             a ground contact of the physics of the entity (IsGroundClipModel, IsGroundEntity)
//   delta <id> a(3)                              the delta view angles of an actor
//   pbounds b(6) | penabled 0|1 | pid n          the clip model of the pusher (its origin and axis are those of entity 0)
//   touch <id>...                                the next answer of gameLocal.clip.EntitiesTouchingBounds (default: none)
//   trace f n(3) d p(3) ent id                   the next result of a translation (endpos = start + move * f)
//   rtrace f e(3) a(9) n(3) d p(3) ent id        the next result of a rotation (endpos e, endAxis a)
//   init | restore | pushed                      InitSavingPushedEntityPositions, RestorePushedEntityPositions, the pushed list
//   translate flags newOrigin(3) translation(3)  idPush::ClipTranslationalPush
//   rotate flags newAxis(9) origin(3) vec(3) angle   idPush::ClipRotationalPush
//   clippush flags oldOrigin(3) oldAxis(9) newOrigin(3) newAxis(9)   idPush::ClipPush
// GOLDEN (floats as their bits, %08X):
//   BOUNDS b(6) -> id...                         EntitiesTouchingBounds
//   CLIPT <id> t(3) pusher|all | CLIPR <id> o(3) v(3) angle pusher|all   ClipTranslation and ClipRotation of a physics
//   PCLIPT s(3) e(3) a(9) mask | PCLIPR s(3) o(3) v(3) angle a(9) mask   gameLocal.clip.Translation and Rotation of the pusher
//   TRANSLATE|ROTATE|SETORIGIN|SETAXIS|SAVE|RESTORE|EVAL|DISABLE|ENABLE <id> ...   what idPush does to a physics
//   PLINK o(3) a(9) | PPOS o(3) a(9) | PENABLE | PDISABLE                          what it does to the clip model of the pusher
//   IMPULSE <id> <pusher> <clipId> p(3) i(3) | EXPLODE <id> | GIB <id> | CRUSH <id> <joint> | SETDELTA <id> a(3)
//   RESULT mass f e(3) a(9) n(3) d p(3) ent id   after every push; NEW o(3) a(9) after clippush; PUSHED n: id...
#include "../idlib/precompiled.h"
#pragma hdrstop
#include "../idlib/math/Simd_Generic.h"
#include <vector>

static FILE *g_out;
static unsigned int fb( float f ) { unsigned int u; memcpy( &u, &f, 4 ); return u; }
static void PF( float f ) { fprintf( g_out, " %08X", fb( f ) ); }
static void PV( const idVec3 &v ) { fprintf( g_out, " %08X %08X %08X", fb( v.x ), fb( v.y ), fb( v.z ) ); }
static void PM( const idMat3 &m ) { PV( m[0] ); PV( m[1] ); PV( m[2] ); }
static void PR( const idRotation &r ) { PV( r.GetOrigin() ); PV( r.GetVec() ); PF( r.GetAngle() ); }

const int MAX_HARNESS_ENTITIES = 16;
typedef int jointHandle_t;
const jointHandle_t INVALID_JOINT = -1;

struct HContact { int type; idVec3 point; idVec3 normal; float dist; int contents; const void *material; int modelFeature; int trmFeature; int entityNum; int id; };
typedef struct { float fraction; idVec3 endpos; idMat3 endAxis; HContact c; } trace_t;

// the queues of the results of the traces
struct HTrace { bool rotation; trace_t t; };
static std::vector<HTrace> g_traces;
static std::vector< std::vector<int> > g_touches;
static trace_t NextTrace( bool rotation, const idVec3 &start, const idVec3 &move ) {
	trace_t t;
	memset( &t, 0, sizeof( t ) );
	t.fraction = 1.0f;
	t.endpos = start + move;
	t.endAxis = mat3_identity;
	if ( !g_traces.empty() ) {
		HTrace h = g_traces[0];
		g_traces.erase( g_traces.begin() );
		t = h.t;
		if ( !h.rotation ) {
			t.endpos = start + move * t.fraction;
		}
	}
	return t;
}

class idEntity;
class idClipModel;

struct HType { int bit; };

class idPhysics {
public:
	static HType Type;
	int id;
	idVec3 origin; idMat3 axis; idVec3 savedOrigin; idMat3 savedAxis;
	int clipMask; int contents; float mass; bool pushable; bool actorPhysics;
	int groundEntity; int groundId;
	idPhysics( void ) : id( 0 ), origin( vec3_origin ), axis( mat3_identity ), savedOrigin( vec3_origin ), savedAxis( mat3_identity ),
		clipMask( -1 ), contents( 1 ), mass( 100.0f ), pushable( true ), actorPhysics( false ), groundEntity( -1 ), groundId( 0 ) {}
	bool IsType( const HType &t ) const { return actorPhysics; }
	bool IsPushable( void ) const { return pushable; }
	int GetClipMask( void ) const { return clipMask; }
	int GetContents( void ) const { return contents; }
	bool IsGroundEntity( int entityNum ) const { return entityNum == groundEntity; }
	bool IsGroundClipModel( int entityNum, int cid ) const { return entityNum == groundEntity && cid == groundId; }
	float GetMass( void ) const { return mass; }
	const idVec3 &GetOrigin( void ) const { return origin; }
	const idMat3 &GetAxis( void ) const { return axis; }
	void SetOrigin( const idVec3 &o ) { fprintf( g_out, "SETORIGIN %d", id ); PV( o ); fprintf( g_out, "\n" ); origin = o; }
	void SetAxis( const idMat3 &a ) { fprintf( g_out, "SETAXIS %d", id ); PM( a ); fprintf( g_out, "\n" ); axis = a; }
	void Translate( const idVec3 &t ) { fprintf( g_out, "TRANSLATE %d", id ); PV( t ); fprintf( g_out, "\n" ); origin += t; }
	void Rotate( const idRotation &r ) {
		idRotation rr = r;
		fprintf( g_out, "ROTATE %d", id ); PR( rr ); fprintf( g_out, "\n" );
		origin = rr * origin;
		axis *= rr.ToMat3();
	}
	void ClipTranslation( trace_t &results, const idVec3 &translation, const idClipModel *model ) const {
		fprintf( g_out, "CLIPT %d", id ); PV( translation ); fprintf( g_out, " %s\n", model ? "pusher" : "all" );
		results = NextTrace( false, origin, translation );
	}
	void ClipRotation( trace_t &results, const idRotation &rotation, const idClipModel *model ) const {
		fprintf( g_out, "CLIPR %d", id ); PR( rotation ); fprintf( g_out, " %s\n", model ? "pusher" : "all" );
		results = NextTrace( true, origin, vec3_origin );
	}
	void SaveState( void ) { fprintf( g_out, "SAVE %d\n", id ); savedOrigin = origin; savedAxis = axis; }
	void RestoreState( void ) { fprintf( g_out, "RESTORE %d\n", id ); origin = savedOrigin; axis = savedAxis; }
	bool EvaluateContacts( void ) { fprintf( g_out, "EVAL %d\n", id ); return false; }
	void DisableClip( void ) { fprintf( g_out, "DISABLE %d\n", id ); }
	void EnableClip( void ) { fprintf( g_out, "ENABLE %d\n", id ); }
	idClipModel *GetClipModel( void ) const;
};
HType idPhysics::Type = { 1 };
class idPhysics_Actor { public: static HType Type; };
HType idPhysics_Actor::Type = { 1 };

class idClip;
class idClipModel {
public:
	idEntity *entity; int id; idBounds bounds; bool enabled; idPhysics *physics;
	idClipModel( void ) : entity( NULL ), id( 0 ), enabled( true ), physics( NULL ) { bounds = idBounds( idVec3( -8, -8, -8 ), idVec3( 8, 8, 8 ) ); }
	const idBounds &GetBounds( void ) const { return bounds; }
	const idVec3 &GetOrigin( void ) const { return physics->origin; }
	const idMat3 &GetAxis( void ) const { return physics->axis; }
	bool IsEnabled( void ) const { return enabled; }
	bool IsTraceModel( void ) const { return true; }
	void Enable( void ) { fprintf( g_out, "PENABLE\n" ); enabled = true; }
	void Disable( void ) { fprintf( g_out, "PDISABLE\n" ); enabled = false; }
	idEntity *GetEntity( void ) const { return entity; }
	int GetId( void ) const { return id; }
	void Link( idClip &clp, idEntity *ent, int newId, const idVec3 &newOrigin, const idMat3 &newAxis, int renderModelHandle = -1 ) {
		fprintf( g_out, "PLINK" ); PV( newOrigin ); PM( newAxis ); fprintf( g_out, "\n" );
		physics->origin = newOrigin; physics->axis = newAxis;
	}
	void SetPosition( const idVec3 &newOrigin, const idMat3 &newAxis ) {
		fprintf( g_out, "PPOS" ); PV( newOrigin ); PM( newAxis ); fprintf( g_out, "\n" );
		physics->origin = newOrigin; physics->axis = newAxis;
	}
};
static idClipModel g_pusherModel;
idClipModel *idPhysics::GetClipModel( void ) const { return &g_pusherModel; }

class idEventDef { public: const char *name; idEventDef( const char *n ) : name( n ) {} };
static const idEventDef EV_Explode( "explode" );
static const idEventDef EV_Gib( "gib" );

struct HSpawnArgs { bool gib; bool GetBool( const char *key ) const { return gib; } };

class idEntity {
public:
	static HType Type;
	int kinds;
	int entityNumber;
	idStr name;
	idPhysics physicsObj;
	HSpawnArgs spawnArgs;
	idEntity( void ) : kinds( 1 ), entityNumber( 0 ) { spawnArgs.gib = false; }
	virtual ~idEntity( void ) {}
	bool IsType( const HType &t ) const { return ( kinds & t.bit ) != 0; }
	idPhysics *GetPhysics( void ) const { return const_cast<idPhysics *>( &physicsObj ); }
	bool ProcessEvent( const idEventDef *ev ) { fprintf( g_out, "EXPLODE %d\n", entityNumber ); return true; }
	bool ProcessEvent( const idEventDef *ev, const char *arg ) { fprintf( g_out, "GIB %d\n", entityNumber ); return true; }
	void Damage( idEntity *inflictor, idEntity *attacker, const idVec3 &dir, const char *damageDefName, const float damageScale,
		const int location ) {
		fprintf( g_out, "CRUSH %d %d\n", entityNumber, location );
	}
	void ApplyImpulse( idEntity *ent, int cid, const idVec3 &point, const idVec3 &impulse ) {
		fprintf( g_out, "IMPULSE %d %d %d", entityNumber, ent ? ent->entityNumber : -1, cid ); PV( point ); PV( impulse );
		fprintf( g_out, "\n" );
	}
};
HType idEntity::Type = { 1 };

class idActor : public idEntity {
public:
	static HType Type;
	idAngles deltaViewAngles;
	idActor( void ) { kinds = 1 | 2; deltaViewAngles.Zero(); }
	const idAngles &GetDeltaViewAngles( void ) const { return deltaViewAngles; }
	void SetDeltaViewAngles( const idAngles &delta ) {
		fprintf( g_out, "SETDELTA %d", entityNumber ); PF( delta.pitch ); PF( delta.yaw ); PF( delta.roll ); fprintf( g_out, "\n" );
		deltaViewAngles = delta;
	}
};
HType idActor::Type = { 2 };
class idPlayer : public idActor { public: static HType Type; bool noclip; idPlayer( void ) : noclip( false ) { kinds = 1 | 2 | 4; } };
HType idPlayer::Type = { 4 };
class idMoveable : public idEntity { public: static HType Type; idMoveable( void ) { kinds = 1 | 8; } };
HType idMoveable::Type = { 8 };
class idProjectile : public idEntity { public: static HType Type; idProjectile( void ) { kinds = 1 | 16; } };
HType idProjectile::Type = { 16 };
class idAFEntity_Base : public idEntity {
public:
	static HType Type; bool activeAF;
	idAFEntity_Base( void ) : activeAF( false ) { kinds = 1 | 32; }
	bool IsActiveAF( void ) const { return activeAF; }
};
HType idAFEntity_Base::Type = { 32 };
class idMoveableItem : public idEntity { public: static HType Type; idMoveableItem( void ) { kinds = 1 | 64; } };
HType idMoveableItem::Type = { 64 };

static idEntity *g_all[MAX_HARNESS_ENTITIES];

class idClip {
public:
	int EntitiesTouchingBounds( const idBounds &bounds, int contentMask, idEntity **entityList, int maxCount ) const {
		fprintf( g_out, "BOUNDS" ); PV( bounds[0] ); PV( bounds[1] ); fprintf( g_out, " ->" );
		int n = 0;
		if ( !g_touches.empty() ) {
			for ( size_t i = 0; i < g_touches[0].size(); i++ ) {
				entityList[n++] = g_all[g_touches[0][i]];
				fprintf( g_out, " %d", g_touches[0][i] );
			}
			g_touches.erase( g_touches.begin() );
		}
		fprintf( g_out, "\n" );
		return n;
	}
	bool Translation( trace_t &results, const idVec3 &start, const idVec3 &end, const idClipModel *mdl, const idMat3 &trmAxis,
		int contentMask, const idEntity *passEntity ) {
		fprintf( g_out, "PCLIPT" ); PV( start ); PV( end ); PM( trmAxis ); fprintf( g_out, " %d\n", contentMask );
		results = NextTrace( false, start, end - start );
		return results.fraction < 1.0f;
	}
	bool Rotation( trace_t &results, const idVec3 &start, const idRotation &rotation, const idClipModel *mdl, const idMat3 &trmAxis,
		int contentMask, const idEntity *passEntity ) {
		fprintf( g_out, "PCLIPR" ); PV( start ); PR( rotation ); PM( trmAxis ); fprintf( g_out, " %d\n", contentMask );
		results = NextTrace( true, start, vec3_origin );
		return results.fraction < 1.0f;
	}
};

class idGameLocal {
public:
	idClip clip;
	void Error( const char *fmt, ... ) {
		va_list a; char buf[1024]; va_start( a, fmt ); vsprintf( buf, fmt, a ); va_end( a );
		fprintf( g_out, "ERROR %s\n", buf ); fclose( g_out ); exit( 3 );
	}
};
static idGameLocal gameLocal;

// ------------------------------------------------------------------------------------------ the REAL code

@@DECLARATIONS@@

static idPush g_push;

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
static idEntity *E( const idStr &s ) { return g_all[I( s )]; }

static void WriteResult( float mass, const trace_t &t ) {
	fprintf( g_out, "RESULT" ); PF( mass ); PF( t.fraction ); PV( t.endpos ); PM( t.endAxis ); PV( t.c.normal ); PF( t.c.dist );
	PV( t.c.point ); fprintf( g_out, " %d %d\n", t.c.entityNum, t.c.id );
}

int main( int argc, char **argv ) {
	if ( argc < 3 ) { printf( "usage: harness_push <scenario> <golden>\n" ); return 2; }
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

	memset( g_all, 0, sizeof( g_all ) );
	idEntity pusher;
	pusher.entityNumber = 0;
	pusher.name = "pusher";
	pusher.physicsObj.pushable = false;
	g_all[0] = &pusher;
	g_pusherModel.entity = &pusher;
	g_pusherModel.physics = &pusher.physicsObj;

	char buf[4096];
	while ( fgets( buf, sizeof( buf ), in ) ) {
		idStr line( buf );
		line.StripTrailingWhitespace();
		std::vector<idStr> w = Split( line );
		if ( w.empty() || w[0][0] == '#' ) continue;
		fprintf( g_out, "CMD %s\n", line.c_str() );
		const idStr &c = w[0];
		if ( c == "entity" ) {
			idEntity *e;
			if ( w[2] == "actor" ) e = new idActor;
			else if ( w[2] == "player" ) e = new idPlayer;
			else if ( w[2] == "moveable" ) e = new idMoveable;
			else if ( w[2] == "projectile" ) e = new idProjectile;
			else if ( w[2] == "af" ) e = new idAFEntity_Base;
			else if ( w[2] == "moveableitem" ) e = new idMoveableItem;
			else e = new idEntity;
			e->entityNumber = I( w[1] ); e->physicsObj.id = e->entityNumber; e->name = va( "ent%d", e->entityNumber );
			g_all[e->entityNumber] = e;
		}
		else if ( c == "origin" ) { E( w[1] )->physicsObj.origin = V( w, 2 ); }
		else if ( c == "axis" ) { E( w[1] )->physicsObj.axis = M( w, 2 ); }
		else if ( c == "mask" ) { E( w[1] )->physicsObj.clipMask = I( w[2] ); }
		else if ( c == "contents" ) { E( w[1] )->physicsObj.contents = I( w[2] ); }
		else if ( c == "mass" ) { E( w[1] )->physicsObj.mass = F( w[2] ); }
		else if ( c == "pushable" ) { E( w[1] )->physicsObj.pushable = I( w[2] ) != 0; }
		else if ( c == "actorphys" ) { E( w[1] )->physicsObj.actorPhysics = I( w[2] ) != 0; }
		else if ( c == "noclip" ) { static_cast<idPlayer *>( E( w[1] ) )->noclip = I( w[2] ) != 0; }
		else if ( c == "gib" ) { E( w[1] )->spawnArgs.gib = I( w[2] ) != 0; }
		else if ( c == "activeaf" ) { static_cast<idAFEntity_Base *>( E( w[1] ) )->activeAF = I( w[2] ) != 0; }
		else if ( c == "ground" ) { E( w[1] )->physicsObj.groundEntity = I( w[2] ); E( w[1] )->physicsObj.groundId = I( w[3] ); }
		else if ( c == "delta" ) { static_cast<idActor *>( E( w[1] ) )->deltaViewAngles = idAngles( F( w[2] ), F( w[3] ), F( w[4] ) ); }
		else if ( c == "pbounds" ) { g_pusherModel.bounds = idBounds( V( w, 1 ), V( w, 4 ) ); }
		else if ( c == "penabled" ) { g_pusherModel.enabled = I( w[1] ) != 0; }
		else if ( c == "pid" ) { g_pusherModel.id = I( w[1] ); }
		else if ( c == "touch" ) {
			std::vector<int> list;
			for ( size_t i = 1; i < w.size(); i++ ) list.push_back( I( w[i] ) );
			g_touches.push_back( list );
		}
		else if ( c == "trace" ) {
			HTrace h; memset( &h, 0, sizeof( h ) ); h.rotation = false;
			h.t.fraction = F( w[1] ); h.t.c.normal = V( w, 2 ); h.t.c.dist = F( w[5] ); h.t.c.point = V( w, 6 );
			h.t.c.entityNum = I( w[9] ); h.t.c.id = I( w[10] ); h.t.endAxis = mat3_identity;
			g_traces.push_back( h );
		}
		else if ( c == "rtrace" ) {
			HTrace h; memset( &h, 0, sizeof( h ) ); h.rotation = true;
			h.t.fraction = F( w[1] ); h.t.endpos = V( w, 2 ); h.t.endAxis = M( w, 5 ); h.t.c.normal = V( w, 14 );
			h.t.c.dist = F( w[17] ); h.t.c.point = V( w, 18 ); h.t.c.entityNum = I( w[21] ); h.t.c.id = I( w[22] );
			g_traces.push_back( h );
		}
		else if ( c == "init" ) { g_push.InitSavingPushedEntityPositions(); }
		else if ( c == "restore" ) { g_push.RestorePushedEntityPositions(); }
		else if ( c == "pushed" ) {
			fprintf( g_out, "PUSHED %d:", g_push.GetNumPushedEntities() );
			for ( int i = 0; i < g_push.GetNumPushedEntities(); i++ ) fprintf( g_out, " %d", g_push.GetPushedEntity( i )->entityNumber );
			fprintf( g_out, "\n" );
		}
		else if ( c == "translate" ) {
			trace_t t;
			float mass = g_push.ClipTranslationalPush( t, &pusher, I( w[1] ), V( w, 2 ), V( w, 5 ) );
			WriteResult( mass, t );
		}
		else if ( c == "rotate" ) {
			trace_t t;
			idRotation r( V( w, 11 ), V( w, 14 ), F( w[17] ) );
			float mass = g_push.ClipRotationalPush( t, &pusher, I( w[1] ), M( w, 2 ), r );
			WriteResult( mass, t );
		}
		else if ( c == "clippush" ) {
			trace_t t;
			idVec3 newOrigin = V( w, 14 );
			idMat3 newAxis = M( w, 17 );
			float mass = g_push.ClipPush( t, &pusher, I( w[1] ), V( w, 2 ), M( w, 5 ), newOrigin, newAxis );
			WriteResult( mass, t );
			fprintf( g_out, "NEW" ); PV( newOrigin ); PM( newAxis ); fprintf( g_out, "\n" );
		}
		else { fprintf( g_out, "ERROR unknown command %s\n", c.c_str() ); }
	}
	fclose( g_out );
	fclose( in );
	return 0;
}
