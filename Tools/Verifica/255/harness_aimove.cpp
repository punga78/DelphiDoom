// Issue #255 (Doom 3, the AI that fights, T4): driver of the parity harness of the moves of idAI toward the enemy on the
// REAL navigation. Written for this repository (GPL v2 or later). Build-Harness-AIMove.ps1 puts in front of this text the
// head of Tests\Data\MapFile\harness\aas_driver.cpp.txt (files in memory, idCommon that prints "P:" and "W:" lines), links
// it with the REAL idlib and the REAL idAASLocal (AAS.cpp, AAS_routing.cpp, AAS_pathing.cpp, AASFile*.cpp) and cuts out of
// Reference\doom3\neo at build time, for the @@...@@ markers (nothing of Doom 3 is stored in the repository):
//   game\ai\AI.h           moveType_t, moveCommand_t, talkState_t, moveStatus_t; the class idAASFindAttackPosition
//   game\ai\AI.cpp         idAASFindAttackPosition (constructor, destructor, TestArea), idAI::ReachedPos,
//                          PointReachableAreaNum, PathToGoal, StopMove, MoveToEnemy, MoveToAttackPosition, ClearEnemy,
//                          EnemyDead, SetEnemyPosition, SetEnemy, GetMovePos
//   game\ai\AI_events.cpp  idAI::Event_MoveToEnemy, Event_MoveToAttackPosition, Event_CanReachEnemy,
//                          Event_CanReachEntity, Event_GetReachableEntityPosition
//   game\Actor.cpp         idActor::GetAASLocation
// The AI, the actors, the PVS, the aim and the game are fakes with the members the real code uses; the wandering
// (NewWanderDir, StepDirection) prints WANDER: the scenarios do not reach it (the Delphi twin has no fake of it).
// The Delphi twin is Tests\Source\DelphiDoom.Tests.D3Game.AIMoveScenario.pas: every line printed here is printed there.
//
// Usage: harness_aimove.exe <folder of the .aas files> <scenario.scn> <golden.txt>
//
// SCENARIO (one command per line, '#' lines and empty lines skipped, every command echoed as "CMD <line>"):
//   aas <file> <crc> | aas none            the navigation of the AI (idAASLocal::Init), or none
//   time <ms> | movetype <n>               gameLocal.time, move.moveType
//   origin v(3) | bounds min(3) max(3)     the physics of the AI (abs bounds = origin + bounds)
//   actor <id 1..3> origin(3) eye(3) health   an actor: its origin, EyeOffset, health
//   floor <id> pos(3) <onground 0|1>       idEntity::GetFloorPos( 64 ) of the actor
//   ladder <id> <0|1>                      idActor::OnLadder
//   abs <id> min(3) max(3)                 the absolute bounds of the actor
//   visible <0|1>                          AI_ENEMY_VISIBLE
//   anim <name> offset(3)                  an animation of the legs (GetAnim gives 1, 2... in order) and its launch offset
//   aim <0|1> | pvs <0|1>                  the next results of GetAimDir and InCurrentPVS (default 1)
//   setenemy <id|0> | clearenemy           idAI::SetEnemy, idAI::ClearEnemy
//   movetoenemy | movetoattack <id|0> <anim>   Event_MoveToEnemy, Event_MoveToAttackPosition
//   canreach                               Event_CanReachEnemy
//   canreachentity <id|0> | notactor <id>  Event_CanReachEntity of the actor (0: NULL); the actor is not an idActor
//   reachablepos <id>                      Event_GetReachableEntityPosition of the actor (RETURNV v(3))
//   movepos                                GetMovePos
// GOLDEN (floats as their bits, %08X), after every action:
//   MOVE command status toAreaNum dest(3) anim startTime speed  AI_MOVE_DONE AI_FORWARD AI_DEST_UNREACHABLE
//   ENEMY id visible(3) reachable(3) visibleReachable(3)
//   and during it: AIM from(3) <result> | PVSAREAS min(3) max(3) | PVSSETUP | PVSTEST <result> | PVSFREE |
//   RETURN <0|1> | MOVEPOS <0|1> seek(3) | WANDER | ERROR <text>

FILE *g_out;
static void PV( const idVec3 &v ) { fprintf( g_out, " %08X %08X %08X", F( v.x ), F( v.y ), F( v.z ) ); }
void HPrintVector( const idVec3 &v ) { PV( v ); }

@@ENUMS@@

static const int ANIMCHANNEL_LEGS = 2;
static const int SE_BLOCKED = 1;

struct HCVarBool { bool value; bool GetBool( void ) const { return value; } };
static HCVarBool ai_debugMove = { false };
class HRenderWorld {
public:
	void DebugLine( const idVec4 &, const idVec3 &, const idVec3 &, const int = 0, const bool = true ) {}
	void DebugArrow( const idVec4 &, const idVec3 &, const idVec3 &, int, int = 0 ) {}
};
static HRenderWorld hRenderWorld;
static HRenderWorld *gameRenderWorld = &hRenderWorld;
static idVec4 colorYellow, colorCyan;

template< class type > class idEntityPtr {
public:
	type *p;
	idEntityPtr( void ) : p( NULL ) {}
	idEntityPtr &operator=( type *e ) { p = e; return *this; }
	type *GetEntity( void ) const { return p; }
};

class HPhysics {
public:
	idVec3 origin; idBounds bounds; idBounds absBounds; idMat3 gravityAxis;
	HPhysics( void ) : origin( vec3_origin ), gravityAxis( mat3_identity ) { bounds.Zero(); absBounds.Zero(); }
	const idVec3 &GetOrigin( int id = 0 ) const { return origin; }
	const idBounds &GetAbsBounds( int id = -1 ) const { return absBounds; }
	const idMat3 &GetGravityAxis( void ) const { return gravityAxis; }
};

struct HType { int bit; };

class idEntity {
public:
	static const int MAX_PVS_AREAS = 4;
	static HType Type;
	int kinds;
	bool IsType( const HType &t ) const { return ( kinds & t.bit ) != 0; }
	int number;
	int health;
	HPhysics physics;
	HPhysics *phys;
	idVec3 floorPos;
	bool onGround;
	idEntity( void ) : kinds( 1 ), number( 0 ), health( 100 ), phys( &physics ), floorPos( vec3_origin ), onGround( true ) {}
	virtual ~idEntity( void ) {}
	HPhysics *GetPhysics( void ) const { return phys; }
	bool GetFloorPos( float max_dist, idVec3 &floorpos ) const { floorpos = floorPos; return onGround; }
};

class idActor : public idEntity {
public:
	idVec3 eyeOffset;
	bool onLadder;
	idLinkList<idActor> enemyList;
	static HType Type;
	idActor( void ) : eyeOffset( vec3_origin ), onLadder( false ) { kinds = 1 | 2; enemyList.SetOwner( this ); }
	idVec3 EyeOffset( void ) const { return eyeOffset; }
	bool OnLadder( void ) const { return onLadder; }
	void GetAASLocation( idAAS *aas, idVec3 &pos, int &areaNum ) const;
};
HType idEntity::Type = { 1 };
HType idActor::Type = { 2 };

class idThread {
public:
	static int returned;
	static idVec3 returnedVector;
	static void ReturnInt( int i ) { returned = i; }
	static void ReturnVector( const idVec3 &v ) { returnedVector = v; }
};
int idThread::returned = -1;
idVec3 idThread::returnedVector;

idGameLocal gameLocal;
void idGameLocal::Printf( const char *fmt, ... ) { char b[4096]; va_list ap; va_start( ap, fmt ); vsprintf( b, fmt, ap ); va_end( ap ); printf( "P: %s\n", esc( b ) ); }
void idGameLocal::Warning( const char *fmt, ... ) { char b[4096]; va_list ap; va_start( ap, fmt ); vsprintf( b, fmt, ap ); va_end( ap ); printf( "W: %s\n", esc( b ) ); }
void idGameLocal::Error( const char *fmt, ... ) {
	va_list a; char buf[1024]; va_start( a, fmt ); vsprintf( buf, fmt, a ); va_end( a );
	fprintf( g_out, "ERROR %s\n", buf ); fclose( g_out ); exit( 3 );
}
// the debug drawing (AAS_debug.cpp) is not linked
void idAASLocal::Test( const idVec3 & ) {}
void idAASLocal::ShowWalkPath( const idVec3 &, int, const idVec3 & ) const {}
void idAASLocal::ShowFlyPath( const idVec3 &, int, const idVec3 & ) const {}

typedef struct predictedPath_s {
	idVec3 endPos; idVec3 endVelocity; idVec3 endNormal; int endTime; int endEvent; const idEntity *blockingEntity;
} predictedPath_t;

class idMoveState {
public:
	moveType_t moveType;
	moveCommand_t moveCommand;
	moveStatus_t moveStatus;
	idVec3 moveDest;
	idVec3 moveDir;
	idEntityPtr<idEntity> goalEntity;
	idVec3 goalEntityOrigin;
	int toAreaNum;
	int startTime;
	int duration;
	float speed;
	float range;
	float wanderYaw;
	int nextWanderTime;
	int blockTime;
	idEntityPtr<idEntity> obstacle;
	idVec3 lastMoveOrigin;
	int lastMoveTime;
	int anim;
	idMoveState( void ) : moveType( MOVETYPE_ANIM ), moveCommand( MOVE_NONE ), moveStatus( MOVE_STATUS_DONE ),
		moveDest( vec3_origin ), moveDir( 1, 0, 0 ), goalEntityOrigin( vec3_origin ), toAreaNum( 0 ), startTime( 0 ),
		duration( 0 ), speed( 0 ), range( 0 ), wanderYaw( 0 ), nextWanderTime( 0 ), blockTime( 0 ),
		lastMoveOrigin( vec3_origin ), lastMoveTime( 0 ), anim( 0 ) {}
};

class idAI;

@@ATTACKCLASS@@

class idAI : public idActor {
public:
	idAAS *aas;
	int travelFlags;
	idMoveState move;
	HPhysics physicsObj;
	idMat3 viewAxis;
	float fly_speed;
	int fly_offset;
	idEntityPtr<idActor> enemy;
	idLinkList<idActor> enemyNode;
	idVec3 lastVisibleEnemyPos;
	idVec3 lastVisibleEnemyEyeOffset;
	idVec3 lastVisibleReachableEnemyPos;
	idVec3 lastReachableEnemyPos;
	idList<idVec3> missileLaunchOffset;
	std::vector<idStr> animNames;
	std::vector<int> aims;
	bool AI_MOVE_DONE, AI_FORWARD, AI_DEST_UNREACHABLE, AI_OBSTACLE_IN_PATH, AI_BLOCKED;
	bool AI_ENEMY_VISIBLE, AI_ENEMY_IN_FOV, AI_ENEMY_DEAD, AI_DEAD;
	idAI( void ) : aas( NULL ), travelFlags( TFL_WALK | TFL_AIR ), viewAxis( mat3_identity ), fly_speed( 100.0f ),
		fly_offset( 0 ), lastVisibleEnemyPos( vec3_origin ), lastVisibleEnemyEyeOffset( vec3_origin ),
		lastVisibleReachableEnemyPos( vec3_origin ), lastReachableEnemyPos( vec3_origin ),
		AI_MOVE_DONE( false ), AI_FORWARD( false ), AI_DEST_UNREACHABLE( false ), AI_OBSTACLE_IN_PATH( false ),
		AI_BLOCKED( false ), AI_ENEMY_VISIBLE( false ), AI_ENEMY_IN_FOV( false ), AI_ENEMY_DEAD( false ),
		AI_DEAD( false ) {
		enemyNode.SetOwner( this );
		phys = &physicsObj;
	}
	int GetAnim( int channel, const char *name ) {
		for ( size_t i = 0; i < animNames.size(); i++ ) if ( animNames[i] == name ) return ( int )i + 1;
		return 0;
	}
	bool GetAimDir( const idVec3 &firePos, idEntity *aimAtEnt, const idEntity *ignore, idVec3 &aimDir ) const {
		idAI *self = const_cast<idAI *>( this );
		bool r = true;
		if ( !self->aims.empty() ) { r = self->aims[0] != 0; self->aims.erase( self->aims.begin() ); }
		fprintf( g_out, "AIM" ); PV( firePos ); fprintf( g_out, " %d\n", r ? 1 : 0 );
		aimDir = vec3_origin;
		return r;
	}
	bool NewWanderDir( const idVec3 &dest ) { fprintf( g_out, "WANDER\n" ); return false; }
	bool StepDirection( float dir ) { fprintf( g_out, "WANDER\n" ); return false; }
	void SetChatSound( void ) {}
	bool MoveToEntity( idEntity *ent ) { fprintf( g_out, "WANDER\n" ); return false; }
	static bool PredictPath( const idEntity *ent, const idAAS *aas, const idVec3 &start, const idVec3 &velocity,
		int totalTime, int frameTime, int stopEvent, predictedPath_t &path ) {
		fprintf( g_out, "WANDER\n" ); memset( &path, 0, sizeof( path ) ); return false;
	}
	bool ReachedPos( const idVec3 &pos, const moveCommand_t moveCommand ) const;
	int PointReachableAreaNum( const idVec3 &pos, const float boundsScale = 2.0f ) const;
	bool PathToGoal( aasPath_t &path, int areaNum, const idVec3 &origin, int goalAreaNum, const idVec3 &goalOrigin ) const;
	void StopMove( moveStatus_t status );
	bool MoveToEnemy( void );
	bool MoveToAttackPosition( idEntity *ent, int attack_anim );
	void ClearEnemy( void );
	void EnemyDead( void );
	void SetEnemyPosition( void );
	void SetEnemy( idActor *newEnemy );
	bool GetMovePos( idVec3 &seekPos );
	void Event_MoveToEnemy( void );
	void Event_MoveToAttackPosition( idEntity *entity, const char *attack_anim );
	void Event_CanReachEnemy( void );
	void Event_CanReachEntity( idEntity *ent );
	void Event_GetReachableEntityPosition( idEntity *ent );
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
static float FV( const idStr &s ) { return (float)atof( s.c_str() ); }
static idVec3 V( const std::vector<idStr> &w, size_t i ) { return idVec3( FV( w[i] ), FV( w[i + 1] ), FV( w[i + 2] ) ); }

static idAI g_ai;
static idActor g_actors[4];

static int ActorId( const idEntity *e ) {
	for ( int i = 1; i < 4; i++ ) if ( e == &g_actors[i] ) return i;
	return 0;
}

static void PrintState( void ) {
	const idMoveState &m = g_ai.move;
	fprintf( g_out, "MOVE %d %d %d", ( int )m.moveCommand, ( int )m.moveStatus, m.toAreaNum ); PV( m.moveDest );
	fprintf( g_out, " %d %d %08X %d %d %d\n", m.anim, m.startTime, F( m.speed ), g_ai.AI_MOVE_DONE ? 1 : 0,
		g_ai.AI_FORWARD ? 1 : 0, g_ai.AI_DEST_UNREACHABLE ? 1 : 0 );
	fprintf( g_out, "ENEMY %d", ActorId( g_ai.enemy.GetEntity() ) ); PV( g_ai.lastVisibleEnemyPos );
	PV( g_ai.lastReachableEnemyPos ); PV( g_ai.lastVisibleReachableEnemyPos ); fprintf( g_out, "\n" );
}

static void SetAbs( HPhysics &p ) { p.absBounds = idBounds( p.origin + p.bounds[0], p.origin + p.bounds[1] ); }

int main( int argc, char **argv ) {
	idLib::common = &theCommon; idLib::fileSystem = &theFs; fileSystem = &theFs; common = &theCommon;
	idMath::Init(); idDict::Init();
	if ( argc < 4 ) { printf( "usage: harness_aimove <aas folder> <scenario> <golden>\n" ); return 2; }
	FILE *in = fopen( argv[2], "rb" );
	if ( !in ) { printf( "cannot read %s\n", argv[2] ); return 2; }
	g_out = fopen( argv[3], "wb" );
	if ( !g_out ) { printf( "cannot write %s\n", argv[3] ); return 2; }
	for ( int i = 1; i < 4; i++ ) g_actors[i].number = i;
	// the static objects are made before the constants of the idlib (mat3_identity is still zero then)
	g_ai.physicsObj.gravityAxis = mat3_identity;
	g_ai.viewAxis = mat3_identity;
	idAASLocal *nav = NULL;
	char buf[4096], path[1024];
	while ( fgets( buf, sizeof( buf ), in ) ) {
		idStr line( buf );
		line.StripTrailingWhitespace();
		std::vector<idStr> w = Split( line );
		if ( w.empty() || w[0][0] == '#' ) continue;
		fprintf( g_out, "CMD %s\n", line.c_str() );
		fflush( g_out );
		const idStr &c = w[0];
		bool acted = true;
		if ( c == "aas" ) {
			delete nav; nav = NULL; g_ai.aas = NULL;
			if ( w[1] != "none" ) {
				sprintf( path, "%s\\%s", argv[1], w[1].c_str() );
				Blob data = readAll( path );
				numFiles = 0;
				if ( data.p ) { Entry *en = putFile( w[1].c_str() ); en->data.Append( data.p, data.n ); }
				nav = new idAASLocal;
				if ( !nav->Init( w[1], ( unsigned int )strtoul( w[2].c_str(), NULL, 10 ) ) ) { fprintf( g_out, "ERROR init\n" ); return 3; }
				g_ai.aas = nav;
			}
			acted = false;
		}
		else if ( c == "time" ) { gameLocal.time = atoi( w[1].c_str() ); acted = false; }
		else if ( c == "movetype" ) { g_ai.move.moveType = ( moveType_t )atoi( w[1].c_str() ); acted = false; }
		else if ( c == "origin" ) { g_ai.physicsObj.origin = V( w, 1 ); SetAbs( g_ai.physicsObj ); acted = false; }
		else if ( c == "bounds" ) { g_ai.physicsObj.bounds = idBounds( V( w, 1 ), V( w, 4 ) ); SetAbs( g_ai.physicsObj ); acted = false; }
		else if ( c == "actor" ) {
			idActor &a = g_actors[atoi( w[1].c_str() )];
			a.physics.origin = V( w, 2 ); a.eyeOffset = V( w, 5 ); a.health = atoi( w[8].c_str() ); acted = false;
		}
		else if ( c == "floor" ) {
			idActor &a = g_actors[atoi( w[1].c_str() )];
			a.floorPos = V( w, 2 ); a.onGround = atoi( w[5].c_str() ) != 0; acted = false;
		}
		else if ( c == "ladder" ) { g_actors[atoi( w[1].c_str() )].onLadder = atoi( w[2].c_str() ) != 0; acted = false; }
		else if ( c == "abs" ) { g_actors[atoi( w[1].c_str() )].physics.absBounds = idBounds( V( w, 2 ), V( w, 5 ) ); acted = false; }
		else if ( c == "visible" ) { g_ai.AI_ENEMY_VISIBLE = atoi( w[1].c_str() ) != 0; acted = false; }
		else if ( c == "anim" ) {
			// the number 0 is no animation
			if ( g_ai.missileLaunchOffset.Num() == 0 ) { g_ai.missileLaunchOffset.Append( vec3_origin ); }
			g_ai.animNames.push_back( w[1] ); g_ai.missileLaunchOffset.Append( V( w, 2 ) ); acted = false;
		}
		else if ( c == "aim" ) { g_ai.aims.push_back( atoi( w[1].c_str() ) ); acted = false; }
		else if ( c == "pvs" ) { gameLocal.pvs.results.push_back( atoi( w[1].c_str() ) ); acted = false; }
		else if ( c == "setenemy" ) {
			int id = atoi( w[1].c_str() );
			g_ai.SetEnemy( id ? &g_actors[id] : NULL );
		}
		else if ( c == "clearenemy" ) { g_ai.ClearEnemy(); }
		else if ( c == "movetoenemy" ) { g_ai.Event_MoveToEnemy(); }
		else if ( c == "movetoattack" ) {
			int id = atoi( w[1].c_str() );
			g_ai.Event_MoveToAttackPosition( id ? &g_actors[id] : NULL, w[2].c_str() );
		}
		else if ( c == "canreach" ) {
			idThread::returned = -1;
			g_ai.Event_CanReachEnemy();
			fprintf( g_out, "RETURN %d\n", idThread::returned );
		}
		else if ( c == "canreachentity" ) {
			int id = atoi( w[1].c_str() );
			idThread::returned = -1;
			g_ai.Event_CanReachEntity( id ? &g_actors[id] : NULL );
			fprintf( g_out, "RETURN %d\n", idThread::returned );
		}
		else if ( c == "reachablepos" ) {
			// the original reads the entity: a NULL one is not asked
			idThread::returnedVector = idVec3( -1.0f, -1.0f, -1.0f );
			g_ai.Event_GetReachableEntityPosition( &g_actors[atoi( w[1].c_str() )] );
			fprintf( g_out, "RETURNV" ); PV( idThread::returnedVector ); fprintf( g_out, "\n" );
		}
		else if ( c == "notactor" ) { g_actors[atoi( w[1].c_str() )].kinds = 1; acted = false; }
		else if ( c == "movepos" ) {
			idVec3 seek;
			bool r = g_ai.GetMovePos( seek );
			fprintf( g_out, "MOVEPOS %d", r ? 1 : 0 ); PV( seek ); fprintf( g_out, "\n" );
		}
		else { fprintf( g_out, "ERROR unknown command %s\n", c.c_str() ); acted = false; }
		if ( acted ) PrintState();
	}
	delete nav;
	fclose( g_out );
	fclose( in );
	return 0;
}
