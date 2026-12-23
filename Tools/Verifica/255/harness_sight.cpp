// Issue #255 (Doom 3, the perception of the AIs): driver of the parity harness of the sight and of the enemy of idAI. Written
// for this repository (GPL v2 or later). It is linked with the REAL idlib (built as in Tools\Verifica\108) and with the REAL
// game code that Build-Harness-Sight.ps1 cuts out of Reference\doom3\neo at build time and puts where the @@...@@ markers are
// (nothing of Doom 3 is stored in the repository):
//   game\ai\AI.h           ATTACK_*, moveType_t, moveCommand_t, moveStatus_t, stopEvent_t, predictedPath_t
//   game\Entity.cpp        idEntity::GetFloorPos
//   game\Actor.cpp         idActor::EyeOffset, GetEyePosition, CheckFOV, CanSee, GetAASLocation
//   game\ai\AI.cpp         idAI::ReactionTo, EnemyDead, ClearEnemy, EnemyPositionValid, SetEnemyPosition,
//                          UpdateEnemyPosition, SetEnemy, PointReachableAreaNum
//   game\ai\AI_events.cpp  idAI::Event_FindEnemy, Event_FindEnemyAI, Event_CanSeeEntity, Event_EnemyRange, Event_EnemyRange2D,
//                          Event_HeardSound
//   game\Game_local.cpp    idGameLocal::AlertAI, GetAlertEntity (2026-12-20); the block of idAI::Pain that makes an enemy of
//                          the attacker (AI.cpp, wrapped in HReactToDamage)
// The entities, the physics, the clip, the PVS and the game are fakes with the members the real code uses; the AI has no AAS.
//
// Usage: harness_sight.exe <scenario.scn> <golden.txt>
//
// SCENARIO (one command per line, '#' lines and empty lines skipped, every command echoed as "CMD <line>"). Entity 0 is the
// AI; "actor <id> entity|actor|player" makes another one (ids 1..15):
//   time <ms> | playerpvs <0|1>                 gameLocal.time, gameLocal.InPlayerPVS( ai )
//   origin <id> v(3) | gravity <id> v(3) | eye <id> z | ground <id> <0|1>   the physics and eyeOffset.z of an entity
//   view a(9) | fov <dot> | team <id> n | rank <id> n | health <id> n         the view axis and fovDot of the AI; the actors
//   hidden|dormant|notarget|noclip|inpvs <id> <0|1>   the flags (inpvs: in the PVS of the AI for Event_FindEnemyAI)
//   dead <0|1> | movetype <n>                   AI_DEAD and move.moveType of the AI
//   client <id> | active <id>                   gameLocal.entities[ numClients++ ], gameLocal.activeEntities.AddToEnd
//   trace <fraction> none|world|<id>            the next result of a trace (default: 1 none)
//   checkfov v(3) | cansee <id> <usefov> | reaction <id>   idActor::CheckFOV, idActor::CanSee, idAI::ReactionTo
//   findenemy <usefov> | findenemyai <usefov> | canseeevent <id|none>       the events (RETURN after them)
//   setenemy <id|none> | clearenemy | update | valid | range | range2d     idAI::SetEnemy, ClearEnemy, UpdateEnemyPosition,
//                                               EnemyPositionValid, Event_EnemyRange, Event_EnemyRange2D
//   alert <id|none> | heard <ignore_team> | painfrom <id>   gameLocal.AlertAI, idAI::Event_HeardSound, the enemy of idAI::Pain
//   (2026-12-23, the enemy list) ai <id> | use <id>         another idAI (team 1); the AI the commands act on (0 at the start)
//   aas <0|1> | area <n> | path <0|1>           the navigation of the current AI and the queues of its answers
//   hasenemies <id> | nextenemy <id> <id|none> | closestenemy <id> v(3)   idActor::Event_HasEnemies, Event_NextEnemy,
//                                               Event_ClosestEnemyToPoint of an actor
//   closestreachable <id|none> | dormantbegin | dormantend   idAI::Event_ClosestReachableEnemyOfEntity, DormantBegin, DormantEnd
//   enemies <id>                                the enemy list of the actor: ENEMIES <id>: <id>...
//   AREA p(3) b(6) flags -> area | WALKPATH|FLYPATH area o(3) goalArea g(3) travelFlags -> 0|1   the questions to the navigation
// GOLDEN (floats as their bits, %08X):
//   TRACE s(3) e(3) mask pass                   gameLocal.clip.TracePoint
//   FLOOR o(3) t(3)                             the ClipTranslation of idEntity::GetFloorPos (origin, translation)
//   FOV <0|1> | CANSEE <0|1> | REACTION <n> | VALID <0|1> | CHAT | STOPMOVE <status>
//   RETURN e <id|-1> | RETURN i <n> | RETURN f <bits>
//   STATE enemy <id|-1> visible infov dead unreachable lvp(3) lveo(3) lrp(3) lvrp(3)   after every action
#include "../idlib/precompiled.h"
#pragma hdrstop
#include "../idlib/math/Simd_Generic.h"
#include "../idlib/containers/LinkList.h"
#include <vector>

static FILE *g_out;
static unsigned int fb( float f ) { unsigned int u; memcpy( &u, &f, 4 ); return u; }
static void PV( const idVec3 &v ) { fprintf( g_out, " %08X %08X %08X", fb( v.x ), fb( v.y ), fb( v.z ) ); }

#define gameRenderWorld hGameRenderWorld
#define MASK_OPAQUE CONTENTS_OPAQUE
const float AI_HEARING_RANGE = 2048.0f;
// AREA_REACHABLE_WALK, AREA_REACHABLE_FLY, TFL_WALK, TFL_FLY and TFL_AIR of tools\compilers\aas\AASFile.h
@@AAS_FLAGS@@
const int MAX_HARNESS_ENTITIES = 16;
const int WORLD_ID = 1000;

class idEntity;
@@AI_TYPES@@

struct HCVarBool { bool value; bool GetBool( void ) const { return value; } };
static HCVarBool ai_debugMove = { false };

class HRenderWorld {
public:
	void DebugBounds( const idVec4 &, const idBounds &, const idVec3 & = vec3_origin, const int = 0 ) {}
};
static HRenderWorld hGameRenderWorldImpl;
static HRenderWorld *hGameRenderWorld = &hGameRenderWorldImpl;

struct HContact { int entityNum; int id; idVec3 point; idVec3 normal; };
typedef struct { float fraction; idVec3 endpos; idMat3 endAxis; HContact c; } trace_t;
class idClipModel;
class idReachability;
typedef struct { int type; idVec3 moveGoal; int moveAreaNum; idVec3 secondaryGoal; const idReachability *reachability; } aasPath_t;
struct idAASSettings { idBounds boundingBoxes[1]; };
// the navigation of the command "aas 1" (2026-12-23): the area numbers and the answers of the paths come from the queues
// of the commands "area" and "path" (0 and false when they are empty); every question is written
static std::vector<int> g_areas;
static std::vector<int> g_paths;
class idAAS {
public:
	idAASSettings settings;
	idAAS( void ) { settings.boundingBoxes[0] = idBounds( idVec3( -16, -16, 0 ), idVec3( 16, 16, 72 ) ); }
	const idAASSettings *GetSettings( void ) const { return &settings; }
	int PointReachableAreaNum( const idVec3 &pos, const idBounds &bounds, const int flags ) const {
		int area = 0;
		if ( !g_areas.empty() ) { area = g_areas[0]; g_areas.erase( g_areas.begin() ); }
		fprintf( g_out, "AREA" ); PV( pos ); PV( bounds[0] ); PV( bounds[1] ); fprintf( g_out, " %d -> %d\n", flags, area );
		return area;
	}
	void PushPointIntoAreaNum( int, idVec3 & ) const {}
	bool HPath( const char *what, int areaNum, const idVec3 &origin, int goalAreaNum, const idVec3 &goal, int travelFlags ) const {
		int ok = 0;
		if ( !g_paths.empty() ) { ok = g_paths[0]; g_paths.erase( g_paths.begin() ); }
		fprintf( g_out, "%s %d", what, areaNum ); PV( origin ); fprintf( g_out, " %d", goalAreaNum ); PV( goal );
		fprintf( g_out, " %d -> %d\n", travelFlags, ok );
		return ok != 0;
	}
	bool WalkPathToGoal( aasPath_t &path, int areaNum, const idVec3 &origin, int goalAreaNum, const idVec3 &goal, int travelFlags ) const {
		return HPath( "WALKPATH", areaNum, origin, goalAreaNum, goal, travelFlags );
	}
	bool FlyPathToGoal( aasPath_t &path, int areaNum, const idVec3 &origin, int goalAreaNum, const idVec3 &goal, int travelFlags ) const {
		return HPath( "FLYPATH", areaNum, origin, goalAreaNum, goal, travelFlags );
	}
};
static idAAS g_aas;

// the queue of the results of the traces
static std::vector<float> g_fractions;
static std::vector<int> g_hits;
static void NextTrace( trace_t &results, const idVec3 &start, const idVec3 &end ) {
	float f = 1.0f; int hit = -1;
	if ( !g_fractions.empty() ) { f = g_fractions[0]; hit = g_hits[0]; g_fractions.erase( g_fractions.begin() ); g_hits.erase( g_hits.begin() ); }
	memset( &results, 0, sizeof( results ) );
	results.fraction = f;
	results.endpos = start + ( end - start ) * f;
	results.c.entityNum = hit;
}

class HPhysics {
public:
	idVec3 origin; idVec3 gravityNormal; idMat3 gravityAxis; idBounds bounds; idBounds absBounds; bool groundContacts;
	HPhysics( void ) : origin( vec3_origin ), gravityNormal( 0, 0, -1 ), gravityAxis( mat3_identity ), groundContacts( false ) {
		bounds.Zero(); absBounds.Zero();
	}
	const idVec3 &GetOrigin( int id = 0 ) const { return origin; }
	const idVec3 &GetGravityNormal( void ) const { return gravityNormal; }
	const idMat3 &GetGravityAxis( void ) const { return gravityAxis; }
	const idBounds &GetBounds( int id = -1 ) const { return bounds; }
	const idBounds &GetAbsBounds( int id = -1 ) const { return absBounds; }
	bool HasGroundContacts( void ) const { return groundContacts; }
	void ClipTranslation( trace_t &results, const idVec3 &translation, const idClipModel *model ) const {
		fprintf( g_out, "FLOOR" ); PV( origin ); PV( translation ); fprintf( g_out, "\n" );
		NextTrace( results, origin, origin + translation );
	}
};

struct HType { int bit; };
struct HFlags { bool hidden; bool isDormant; bool notarget; };

class idEntity {
public:
	static HType Type;
	int kinds;
	int id;
	idStr name;
	int health;
	HFlags fl;
	HPhysics physics;
	HPhysics *phys;
	idLinkList<idEntity> activeNode;
	bool inpvs;
	int pvsAreas[1];
	idEntity( void ) : kinds( 1 ), id( 0 ), health( 0 ), phys( &physics ), inpvs( true ) {
		fl.hidden = false; fl.isDormant = false; fl.notarget = false; activeNode.SetOwner( this ); pvsAreas[0] = 0;
	}
	virtual ~idEntity( void ) {}
	bool IsType( const HType &t ) const { return ( kinds & t.bit ) != 0; }
	HPhysics *GetPhysics( void ) const { return phys; }
	bool IsHidden( void ) const { return fl.hidden; }
	const char *GetName( void ) const { return name.c_str(); }
	const int *GetPVSAreas( void ) { pvsAreas[0] = id; return pvsAreas; }
	int GetNumPVSAreas( void ) { return 1; }
	bool GetFloorPos( float max_dist, idVec3 &floorpos ) const;
};
HType idEntity::Type = { 1 };

class idActor : public idEntity {
public:
	static HType Type;
	int team;
	int rank;
	float fovDot;
	idVec3 eyeOffset;
	idMat3 viewAxis;
	idLinkList<idActor> enemyList;
	idLinkList<idActor> enemyNode;
	idActor( void ) : team( 0 ), rank( 0 ), fovDot( 0 ), eyeOffset( vec3_origin ), viewAxis( mat3_identity ) {
		kinds = 1 | 2; enemyList.SetOwner( this ); enemyNode.SetOwner( this );
	}
	bool OnLadder( void ) const { return false; }
	idVec3 EyeOffset( void ) const;
	idVec3 GetEyePosition( void ) const;
	bool CheckFOV( const idVec3 &pos ) const;
	bool CanSee( idEntity *ent, bool useFov ) const;
	void GetAASLocation( idAAS *aas, idVec3 &pos, int &areaNum ) const;
	bool HasEnemies( void ) const;
	idActor *ClosestEnemyToPoint( const idVec3 &pos );
	void Event_HasEnemies( void );
	void Event_NextEnemy( idEntity *ent );
	void Event_ClosestEnemyToPoint( const idVec3 &pos );
	void DormantBegin( void ) {}
	void DormantEnd( void ) {}
};
HType idActor::Type = { 2 };

class idPlayer : public idActor {
public:
	static HType Type;
	bool noclip;
	idPlayer( void ) : noclip( false ) { kinds = 1 | 2 | 4; }
};
HType idPlayer::Type = { 4 };

template< class type > class idEntityPtr {
public:
	type *p;
	idEntityPtr( void ) : p( NULL ) {}
	idEntityPtr &operator=( type *e ) { p = e; return *this; }
	type *GetEntity( void ) const { return p; }
};

struct pvsHandle_t { int i; unsigned int h; };
class HPVS {
public:
	pvsHandle_t SetupCurrentPVS( const int *sourceAreas, const int numSourceAreas ) const { pvsHandle_t h; h.i = 0; h.h = 0; return h; }
	bool InCurrentPVS( const pvsHandle_t handle, const int *targetAreas, int numTargetAreas ) const;
	void FreeCurrentPVS( pvsHandle_t handle ) const {}
};

class HClip {
public:
	void TracePoint( trace_t &results, const idVec3 &start, const idVec3 &end, int contentMask, const idEntity *passEntity ) {
		fprintf( g_out, "TRACE" ); PV( start ); PV( end ); fprintf( g_out, " %d %d\n", contentMask, passEntity ? passEntity->id : -1 );
		NextTrace( results, start, end );
	}
};

class idGameLocal {
public:
	int time;
	int msec;
	int numClients;
	idEntity *entities[MAX_HARNESS_ENTITIES];
	idEntity *all[MAX_HARNESS_ENTITIES];
	idLinkList<idEntity> activeEntities;
	HClip clip;
	HPVS pvs;
	bool playerPVS;
	idEntity worldEntity;
	idGameLocal( void ) : time( 0 ), msec( 16 ), numClients( 0 ), playerPVS( true ), lastAIAlertTime( 0 ) {
		memset( entities, 0, sizeof( entities ) ); memset( all, 0, sizeof( all ) ); worldEntity.id = WORLD_ID;
	}
	bool InPlayerPVS( idEntity *ent ) const { return playerPVS; }
	idEntityPtr<idActor> lastAIAlertEntity;
	int lastAIAlertTime;
	void AlertAI( idEntity *ent );
	idActor *GetAlertEntity( void );
	idEntity *GetTraceEntity( const trace_t &trace ) const {
		if ( trace.c.entityNum == WORLD_ID ) return const_cast<idEntity *>( &worldEntity );
		if ( trace.c.entityNum >= 0 && trace.c.entityNum < MAX_HARNESS_ENTITIES ) return all[trace.c.entityNum];
		return NULL;
	}
	void Error( const char *fmt, ... ) {
		va_list a; char buf[1024]; va_start( a, fmt ); vsprintf( buf, fmt, a ); va_end( a );
		fprintf( g_out, "ERROR %s\n", buf ); fclose( g_out ); exit( 3 );
	}
};
static idGameLocal gameLocal;

bool HPVS::InCurrentPVS( const pvsHandle_t handle, const int *targetAreas, int numTargetAreas ) const {
	idEntity *e = gameLocal.all[targetAreas[0]];
	return e && e->inpvs;
}

class idThread {
public:
	static void ReturnEntity( idEntity *ent ) { fprintf( g_out, "RETURN e %d\n", ent ? ent->id : -1 ); }
	static void ReturnInt( int i ) { fprintf( g_out, "RETURN i %d\n", i ); }
	static void ReturnFloat( float f ) { fprintf( g_out, "RETURN f %08X\n", fb( f ) ); }
};

struct HMove { moveType_t moveType; moveCommand_t moveCommand; int toAreaNum; idVec3 moveDest; };
struct HParticle { int time; };


class idAI : public idActor {
public:
	idEntityPtr<idActor> enemy;
	idVec3 lastReachableEnemyPos;
	idVec3 lastVisibleReachableEnemyPos;
	idVec3 lastVisibleEnemyPos;
	idVec3 lastVisibleEnemyEyeOffset;
	bool AI_DEAD;
	bool AI_ENEMY_VISIBLE;
	bool AI_ENEMY_IN_FOV;
	bool AI_ENEMY_DEAD;
	bool AI_DEST_UNREACHABLE;
	HMove move;
	idAAS *aas;
	float fly_offset;
	int travelFlags;
	idList<HParticle> particles;
	HPhysics &physicsObj;
	idAI( void ) : lastReachableEnemyPos( vec3_origin ), lastVisibleReachableEnemyPos( vec3_origin ), lastVisibleEnemyPos( vec3_origin ),
		lastVisibleEnemyEyeOffset( vec3_origin ), AI_DEAD( false ), AI_ENEMY_VISIBLE( false ), AI_ENEMY_IN_FOV( false ),
		AI_ENEMY_DEAD( false ), AI_DEST_UNREACHABLE( false ), aas( NULL ), fly_offset( 0 ), travelFlags( TFL_WALK | TFL_AIR ),
		physicsObj( physics ) {
		move.moveType = MOVETYPE_ANIM; move.moveCommand = MOVE_NONE; move.toAreaNum = 0; move.moveDest = vec3_origin;
	}
	void SetChatSound( void ) { fprintf( g_out, "CHAT\n" ); }
	void StopMove( moveStatus_t status ) { fprintf( g_out, "STOPMOVE %d\n", ( int )status ); }
	bool PathToGoal( aasPath_t &path, int areaNum, const idVec3 &origin, int goalAreaNum, const idVec3 &goalOrigin ) const;
	void DormantBegin( void );
	void DormantEnd( void );
	void Event_ClosestReachableEnemyOfEntity( idEntity *team_mate );
	static bool PredictPath( const idEntity *ent, const idAAS *aas, const idVec3 &start, const idVec3 &velocity, int totalTime,
		int frameTime, int stopEvent, predictedPath_t &path ) { return false; }
	int PointReachableAreaNum( const idVec3 &pos, const float boundsScale = 2.0f ) const;
	int ReactionTo( const idEntity *ent );
	void EnemyDead( void );
	void ClearEnemy( void );
	bool EnemyPositionValid( void ) const;
	void SetEnemyPosition( void );
	void UpdateEnemyPosition( void );
	void SetEnemy( idActor *newEnemy );
	void Event_FindEnemy( int useFOV );
	void Event_FindEnemyAI( int useFOV );
	void Event_CanSeeEntity( idEntity *ent );
	void Event_EnemyRange( void );
	void Event_EnemyRange2D( void );
	void Event_HeardSound( int ignore_team );
	void HReactToDamage( idEntity *attacker );
};

// ------------------------------------------------------------------------------------------ the REAL code

@@BODIES@@

// the block of idAI::Pain that makes an enemy of the attacker
void idAI::HReactToDamage( idEntity *attacker ) {
	idActor *actor;
@@PAIN_BLOCK@@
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
static idMat3 M( const std::vector<idStr> &w, size_t i ) {
	return idMat3( F( w[i] ), F( w[i + 1] ), F( w[i + 2] ), F( w[i + 3] ), F( w[i + 4] ), F( w[i + 5] ), F( w[i + 6] ), F( w[i + 7] ),
		F( w[i + 8] ) );
}
static idEntity *E( const idStr &s ) { return s == "none" ? NULL : gameLocal.all[I( s )]; }

int main( int argc, char **argv ) {
	if ( argc < 3 ) { printf( "usage: harness_sight <scenario> <golden>\n" ); return 2; }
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
	ai.id = 0;
	ai.team = 1;
	gameLocal.all[0] = &ai;
	idAI *cur = &ai;

	char buf[4096];
	while ( fgets( buf, sizeof( buf ), in ) ) {
		idStr line( buf );
		line.StripTrailingWhitespace();
		std::vector<idStr> w = Split( line );
		if ( w.empty() || w[0][0] == '#' ) continue;
		fprintf( g_out, "CMD %s\n", line.c_str() );
		const idStr &c = w[0];
		bool acted = true;
		if ( c == "time" ) { gameLocal.time = I( w[1] ); acted = false; }
		else if ( c == "playerpvs" ) { gameLocal.playerPVS = I( w[1] ) != 0; acted = false; }
		else if ( c == "actor" ) {
			idEntity *e = w[2] == "player" ? new idPlayer : ( w[2] == "actor" ? (idEntity *)new idActor : new idEntity );
			e->id = I( w[1] ); e->name = va( "ent%d", e->id ); gameLocal.all[e->id] = e; acted = false;
		}
		else if ( c == "origin" ) { E( w[1] )->physics.origin = V( w, 2 ); acted = false; }
		else if ( c == "gravity" ) { E( w[1] )->physics.gravityNormal = V( w, 2 ); acted = false; }
		else if ( c == "eye" ) { static_cast<idActor *>( E( w[1] ) )->eyeOffset.z = F( w[2] ); acted = false; }
		else if ( c == "ground" ) { E( w[1] )->physics.groundContacts = I( w[2] ) != 0; acted = false; }
		else if ( c == "view" ) { cur->viewAxis = M( w, 1 ); acted = false; }
		else if ( c == "fov" ) { cur->fovDot = F( w[1] ); acted = false; }
		else if ( c == "team" ) { static_cast<idActor *>( E( w[1] ) )->team = I( w[2] ); acted = false; }
		else if ( c == "rank" ) { static_cast<idActor *>( E( w[1] ) )->rank = I( w[2] ); acted = false; }
		else if ( c == "health" ) { E( w[1] )->health = I( w[2] ); acted = false; }
		else if ( c == "hidden" ) { E( w[1] )->fl.hidden = I( w[2] ) != 0; acted = false; }
		else if ( c == "dormant" ) { E( w[1] )->fl.isDormant = I( w[2] ) != 0; acted = false; }
		else if ( c == "notarget" ) { E( w[1] )->fl.notarget = I( w[2] ) != 0; acted = false; }
		else if ( c == "noclip" ) { static_cast<idPlayer *>( E( w[1] ) )->noclip = I( w[2] ) != 0; acted = false; }
		else if ( c == "inpvs" ) { E( w[1] )->inpvs = I( w[2] ) != 0; acted = false; }
		else if ( c == "dead" ) { cur->AI_DEAD = I( w[1] ) != 0; acted = false; }
		else if ( c == "movetype" ) {
			// as idAI::Event_SetMoveType sets them (the port computes the travel flags from the move type)
			cur->move.moveType = ( moveType_t )I( w[1] );
			cur->travelFlags = cur->move.moveType == MOVETYPE_FLY ? TFL_WALK | TFL_AIR | TFL_FLY : TFL_WALK | TFL_AIR; acted = false;
		}
		else if ( c == "client" ) { gameLocal.entities[gameLocal.numClients++] = E( w[1] ); acted = false; }
		else if ( c == "active" ) { E( w[1] )->activeNode.AddToEnd( gameLocal.activeEntities ); acted = false; }
		else if ( c == "trace" ) {
			g_fractions.push_back( F( w[1] ) );
			g_hits.push_back( w[2] == "none" ? -1 : ( w[2] == "world" ? WORLD_ID : I( w[2] ) ) ); acted = false;
		}
		else if ( c == "ai" ) {
			idAI *a = new idAI; a->id = I( w[1] ); a->name = va( "ent%d", a->id ); a->team = 1; gameLocal.all[a->id] = a; acted = false;
		}
		else if ( c == "use" ) { cur = static_cast<idAI *>( E( w[1] ) ); acted = false; }
		else if ( c == "aas" ) { cur->aas = I( w[1] ) ? &g_aas : NULL; acted = false; }
		else if ( c == "area" ) { g_areas.push_back( I( w[1] ) ); acted = false; }
		else if ( c == "path" ) { g_paths.push_back( I( w[1] ) ); acted = false; }
		else if ( c == "hasenemies" ) { static_cast<idActor *>( E( w[1] ) )->Event_HasEnemies(); }
		else if ( c == "nextenemy" ) { static_cast<idActor *>( E( w[1] ) )->Event_NextEnemy( E( w[2] ) ); }
		else if ( c == "closestenemy" ) { static_cast<idActor *>( E( w[1] ) )->Event_ClosestEnemyToPoint( V( w, 2 ) ); }
		else if ( c == "closestreachable" ) { cur->Event_ClosestReachableEnemyOfEntity( E( w[1] ) ); }
		else if ( c == "dormantbegin" ) { cur->DormantBegin(); }
		else if ( c == "dormantend" ) { cur->DormantEnd(); }
		else if ( c == "enemies" ) {
			idActor *t = static_cast<idActor *>( E( w[1] ) );
			fprintf( g_out, "ENEMIES %d:", t->id );
			for ( idActor *en = t->enemyList.Next(); en != NULL; en = en->enemyNode.Next() ) { fprintf( g_out, " %d", en->id ); }
			fprintf( g_out, "\n" );
		}
		else if ( c == "checkfov" ) { fprintf( g_out, "FOV %d\n", cur->CheckFOV( V( w, 1 ) ) ? 1 : 0 ); }
		else if ( c == "cansee" ) { fprintf( g_out, "CANSEE %d\n", cur->CanSee( E( w[1] ), I( w[2] ) != 0 ) ? 1 : 0 ); }
		else if ( c == "reaction" ) { fprintf( g_out, "REACTION %d\n", cur->ReactionTo( E( w[1] ) ) ); }
		else if ( c == "findenemy" ) { cur->Event_FindEnemy( I( w[1] ) ); }
		else if ( c == "findenemyai" ) { cur->Event_FindEnemyAI( I( w[1] ) ); }
		else if ( c == "canseeevent" ) { cur->Event_CanSeeEntity( E( w[1] ) ); }
		else if ( c == "setenemy" ) { cur->SetEnemy( static_cast<idActor *>( E( w[1] ) ) ); }
		else if ( c == "clearenemy" ) { cur->ClearEnemy(); }
		else if ( c == "update" ) { cur->UpdateEnemyPosition(); }
		else if ( c == "valid" ) { fprintf( g_out, "VALID %d\n", cur->EnemyPositionValid() ? 1 : 0 ); }
		else if ( c == "range" ) { cur->Event_EnemyRange(); }
		else if ( c == "range2d" ) { cur->Event_EnemyRange2D(); }
		else if ( c == "alert" ) { gameLocal.AlertAI( E( w[1] ) ); }
		else if ( c == "heard" ) { cur->Event_HeardSound( I( w[1] ) ); }
		else if ( c == "painfrom" ) { cur->HReactToDamage( E( w[1] ) ); }
		else { fprintf( g_out, "ERROR unknown command %s\n", c.c_str() ); acted = false; }
		if ( acted ) {
			idActor *en = cur->enemy.GetEntity();
			fprintf( g_out, "STATE enemy %d %d %d %d %d", en ? en->id : -1, cur->AI_ENEMY_VISIBLE ? 1 : 0, cur->AI_ENEMY_IN_FOV ? 1 : 0,
				cur->AI_ENEMY_DEAD ? 1 : 0, cur->AI_DEST_UNREACHABLE ? 1 : 0 );
			PV( cur->lastVisibleEnemyPos ); PV( cur->lastVisibleEnemyEyeOffset ); PV( cur->lastReachableEnemyPos );
			PV( cur->lastVisibleReachableEnemyPos );
			fprintf( g_out, "\n" );
		}
	}
	fclose( g_out );
	fclose( in );
	return 0;
}
