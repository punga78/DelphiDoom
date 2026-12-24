// Issue #255 (Doom 3, the bodies that idPush moves): driver of the parity harness of the parts of idPhysics_RigidBody and
// idPhysics_Monster that the geometric push uses. Written for this repository (GPL v2 or later). It is linked with the REAL idlib
// (built as in Tools\Verifica\108, with idMath::Sin, Cos, SinCos and ACos as the x87 instructions, as the push harness) and with
// the REAL game code that Build-Harness-PushBody.ps1 cuts out of Reference\doom3\neo at build time and puts where the @@...@@
// markers are (nothing of Doom 3 is stored in the repository):
//   game\physics\Physics_RigidBody.h  rigidBodyIState_t, rigidBodyPState_t
//   game\physics\Physics_Monster.h    monsterPState_t
//   game\physics\Physics_RigidBody.cpp  IsPushable, Activate, SaveState, RestoreState, SetOrigin, SetAxis, Translate, Rotate,
//                                       SetPushed, GetPushedLinearVelocity, GetPushedAngularVelocity, SetMaster
//   game\physics\Physics_Monster.cpp    Activate, SaveState, RestoreState, SetOrigin, SetAxis, Translate, Rotate, SetPushed,
//                                       GetPushedLinearVelocity, SetMaster, ApplyImpulse, EnableImpact, DisableImpact
//   game\physics\Physics_Actor.cpp      IsPushable, SetMass, GetMass (as members of idPhysics_Monster)
//   game\physics\Physics_AF.h           AFBodyPState_t, AFPState_t
//   game\physics\Physics_AF.cpp         idPhysics_AF: AddGravity, Rest, Activate, PutToRest, UpdateClipModels, AddPushVelocity,
//                                       IsPushable, SaveState, RestoreState, SetOrigin, SetAxis, Translate, Rotate, SetLinearVelocity,
//                                       SetAngularVelocity, ClipTranslation, ClipRotation, SetPushed, GetPushedLinearVelocity,
//                                       GetPushedAngularVelocity; idAFConstraint_BallAndSocketJoint: SetAnchor, GetAnchor, Translate, Rotate
// The clip model, the entity (its master position and BecomeActive), the contacts and the clip are fakes: the clip model keeps what
// the last Link gave it, BecomeActive writes ACTIVE, every sweep of the clip writes a SWEEP line and answers the next "sweep" of the
// scenario. The bodies of the figure are the members of idAFBody the push reads (mass 2048: a box of 16 at density 0.5).
//
// Usage: harness_pushbody.exe <scenario.scn> <golden.txt>
//
// SCENARIO (one command per line, '#' lines and empty lines skipped, every command echoed as "CMD <line>"):
//   body rigid|monster             a new body of that kind (the clip model linked at the origin, identity axis, id 0)
//   masterpos o(3) a(9)            what self->GetMasterPosition answers
//   master 0|1 orientated          SetMaster( master ? self : NULL, orientated )
//   origin v(3) | axis m(9)        SetOrigin, SetAxis
//   translate v(3)                 Translate
//   rotate o(3) v(3) angle         Rotate( idRotation( o, v, angle ) )
//   save | restore                 SaveState, RestoreState
//   pushed ms                      SetPushed
//   noimpact 0|1                   DisableImpact, EnableImpact
//   mass m | impulse i(3)          idPhysics_Actor::SetMass, idPhysics_Monster::ApplyImpulse (monster only)
//   state                          writes the state
//   body af                        a new articulated figure (gravity 0 0 -1066), no bodies; then:
//   afbody o(3) mask               a body at o (a box clip model, id = its place), with that clip mask
//   afjoint b1 b2 anchor(3)        a ball and socket joint (b2 -1: to the world), SetAnchor( anchor )
//   lock 0|1                       LockWorldConstraints
//   afstart                        UpdateClipModels, PutToRest, Activate (as idAFEntity_Generic::Spawn)
//   velocity|angvel id v(3)        SetLinearVelocity, SetAngularVelocity
//   sweep fraction ent id          what the next sweep of the clip answers (default 1, 4095, 0)
//   cliptrans v(3) [pusher]        ClipTranslation against everything or the clip model of the pusher (origin 1 2 3, axis turned)
//   cliprot o(3) v(3) angle [pusher]  ClipRotation, as cliptrans
//   origin, axis, translate, rotate, save, restore, pushed, noimpact, state as above
// GOLDEN (floats as their bits, %08X):
//   ACTIVE                                       self->BecomeActive( TH_PHYSICS )
//   SWEEP T|TM|R|RM start(3) end(3)|rotation(7) clipId axis(9) mask self|null|model origin(3) axis(9) -> fraction ent id
//   TRACE fraction ent id endpos(3) endAxis(9)
//   AF atRest pushable noMoveTime activateTime lastTimeStep pushVelocity(6)
//   AFBODY i o(3) a(9) velocity(6) force(6) savedOrigin(3) savedAxis(9) clip id o(3) a(9)
//   JOINT i anchor(3)
//   RIGID rest pushable p(3) o(9) lo(3) la(9) pl(3) pa(3) clip id o(3) a(9)
//   MONSTER rest pushable o(3) v(3) lo(3) pv(3) clip id o(3) a(9)
#include "../idlib/precompiled.h"
#pragma hdrstop
#include "../idlib/math/Simd_Generic.h"
#include <vector>

static FILE *g_out;
static unsigned int fb( float f ) { unsigned int u; memcpy( &u, &f, 4 ); return u; }
static void PV( const idVec3 &v ) { fprintf( g_out, " %08X %08X %08X", fb( v.x ), fb( v.y ), fb( v.z ) ); }
static void PM( const idMat3 &m ) { PV( m[0] ); PV( m[1] ); PV( m[2] ); }

const int TH_PHYSICS = 2;
const int ENTITYNUM_NONE = 4095;
const int USERCMD_MSEC = 1000 / 60;

class idEntity {
public:
	idVec3 masterOrigin; idMat3 masterAxis;
	idEntity( void ) : masterOrigin( vec3_origin ), masterAxis( mat3_identity ) {}
	void BecomeActive( int flags ) { fprintf( g_out, "ACTIVE\n" ); }
	void BecomeInactive( int flags ) {}
	bool GetMasterPosition( idVec3 &o, idMat3 &a ) const { o = masterOrigin; a = masterAxis; return true; }
};
static idEntity *g_self = NULL;

struct HContact { idVec3 point; idVec3 normal; float dist; int contents; void *material; int modelFeature; int trmFeature; int entityNum; int id; };
typedef struct { float fraction; idVec3 endpos; idMat3 endAxis; HContact c; } trace_t;

class idClip;
class idClipModel {
public:
	int id; idVec3 origin; idMat3 axis; bool traceModel;
	idClipModel( void ) : id( 0 ), origin( vec3_origin ), axis( mat3_identity ), traceModel( true ) {}
	const idVec3 &GetOrigin( void ) const { return origin; }
	const idMat3 &GetAxis( void ) const { return axis; }
	int GetId( void ) const { return id; }
	bool IsTraceModel( void ) const { return traceModel; }
	int Handle( void ) const { return 0; }
	void Link( idClip &clp, idEntity *ent, int newId, const idVec3 &newOrigin, const idMat3 &newAxis, int renderModelHandle = -1 ) {
		id = newId; origin = newOrigin; axis = newAxis;
	}
};

// the clip of the sweeps of the articulated figure: every query writes its arguments and answers the next scripted result
struct HSweep { float fraction; int entityNum; int id; };
static std::vector<HSweep> g_sweeps;
static void PR( const idRotation &r ) { PV( r.GetOrigin() ); PV( r.GetVec() ); fprintf( g_out, " %08X", fb( r.GetAngle() ) ); }
static void Answer( trace_t &results ) {
	HSweep s = { 1.0f, ENTITYNUM_NONE, 0 };
	if ( !g_sweeps.empty() ) { s = g_sweeps.front(); g_sweeps.erase( g_sweeps.begin() ); }
	memset( &results, 0, sizeof( results ) );
	results.fraction = s.fraction; results.endpos.Zero(); results.endAxis.Identity(); results.c.entityNum = s.entityNum; results.c.id = s.id;
	fprintf( g_out, " -> %08X %d %d\n", fb( results.fraction ), results.c.entityNum, results.c.id );
}
class idClip {
public:
	bool Translation( trace_t &results, const idVec3 &start, const idVec3 &end, const idClipModel *mdl, const idMat3 &trmAxis, int contentMask,
		const idEntity *passEntity ) {
		fprintf( g_out, "SWEEP T" ); PV( start ); PV( end ); fprintf( g_out, " %d", mdl->GetId() ); PM( trmAxis );
		fprintf( g_out, " %d %s", contentMask, passEntity == g_self ? "self" : ( passEntity ? "other" : "null" ) ); Answer( results ); return results.fraction < 1.0f;
	}
	void TranslationModel( trace_t &results, const idVec3 &start, const idVec3 &end, const idClipModel *mdl, const idMat3 &trmAxis, int contentMask,
		int model, const idVec3 &modelOrigin, const idMat3 &modelAxis ) {
		fprintf( g_out, "SWEEP TM" ); PV( start ); PV( end ); fprintf( g_out, " %d", mdl->GetId() ); PM( trmAxis );
		fprintf( g_out, " %d", contentMask ); PV( modelOrigin ); PM( modelAxis ); Answer( results );
	}
	bool Rotation( trace_t &results, const idVec3 &start, const idRotation &rotation, const idClipModel *mdl, const idMat3 &trmAxis, int contentMask,
		const idEntity *passEntity ) {
		fprintf( g_out, "SWEEP R" ); PV( start ); PR( rotation ); fprintf( g_out, " %d", mdl->GetId() ); PM( trmAxis );
		fprintf( g_out, " %d %s", contentMask, passEntity == g_self ? "self" : ( passEntity ? "other" : "null" ) ); Answer( results ); return results.fraction < 1.0f;
	}
	void RotationModel( trace_t &results, const idVec3 &start, const idRotation &rotation, const idClipModel *mdl, const idMat3 &trmAxis, int contentMask,
		int model, const idVec3 &modelOrigin, const idMat3 &modelAxis ) {
		fprintf( g_out, "SWEEP RM" ); PV( start ); PR( rotation ); fprintf( g_out, " %d", mdl->GetId() ); PM( trmAxis );
		fprintf( g_out, " %d", contentMask ); PV( modelOrigin ); PM( modelAxis ); Answer( results );
	}
};
class idGameLocal { public: idClip clip; int time; idGameLocal( void ) : time( 0 ) {} };
static idGameLocal gameLocal;

@@DECLARATIONS@@

// the parts of idAFBody, of the ball and socket joint and of idPhysics_AF that the push uses
class idAFBody {
public:
	idClipModel *clipModel; int clipMask; float mass;
	AFBodyPState_t state[2]; AFBodyPState_t *current; AFBodyPState_t *next; AFBodyPState_t saved;
	idAFBody( void ) : clipModel( NULL ), clipMask( 0 ), mass( 2048.0f ) {
		for ( int i = 0; i < 2; i++ ) {
			state[i].worldOrigin.Zero(); state[i].worldAxis.Identity(); state[i].spatialVelocity.Zero(); state[i].externalForce.Zero();
		}
		current = &state[0]; next = &state[1]; saved = *current;
	}
	idClipModel *GetClipModel( void ) const { return clipModel; }
	const idVec3 &GetWorldOrigin( void ) const { return current->worldOrigin; }
	const idMat3 &GetWorldAxis( void ) const { return current->worldAxis; }
};
class idAFConstraint_ConeLimit { public: void SetAnchor( const idVec3 & ) {} void Translate( const idVec3 & ) {} void Rotate( const idRotation & ) {} };
class idAFConstraint_PyramidLimit { public: void SetAnchor( const idVec3 & ) {} void Translate( const idVec3 & ) {} void Rotate( const idRotation & ) {} };
class idAFConstraint {
public:
	idAFBody *body1; idAFBody *body2;
	virtual ~idAFConstraint( void ) {}
	virtual void Translate( const idVec3 &translation ) {}
	virtual void Rotate( const idRotation &rotation ) {}
};
class idAFConstraint_BallAndSocketJoint : public idAFConstraint {
public:
	idVec3 anchor1, anchor2; idAFConstraint_ConeLimit *coneLimit; idAFConstraint_PyramidLimit *pyramidLimit;
	idAFConstraint_BallAndSocketJoint( idAFBody *b1, idAFBody *b2 ) : coneLimit( NULL ), pyramidLimit( NULL ) { body1 = b1; body2 = b2; anchor1.Zero(); anchor2.Zero(); }
	void SetAnchor( const idVec3 &worldPosition );
	idVec3 GetAnchor( void ) const;
	virtual void Translate( const idVec3 &translation );
	virtual void Rotate( const idRotation &rotation );
};
class idPhysics_AF {
public:
	AFPState_t current, saved;
	idList<idAFBody *> bodies; idList<idAFConstraint *> constraints;
	idAFBody *masterBody; idEntity *self; idVec3 gravityVector;
	bool noImpact, forcePushable, worldConstraintsLocked;
	idPhysics_AF( void ) {
		current.atRest = -1; current.noMoveTime = 0.0f; current.activateTime = 0.0f; current.lastTimeStep = USERCMD_MSEC; current.pushVelocity.Zero();
		saved = current;
		masterBody = NULL; self = NULL; gravityVector.Set( 0.0f, 0.0f, -1066.0f ); noImpact = false; forcePushable = false; worldConstraintsLocked = false;
	}
	bool EvaluateContacts( void ) { return false; }
	void LockWorldConstraints( const bool lock ) { worldConstraintsLocked = lock; }
	void DisableImpact( void ) { noImpact = true; }
	void EnableImpact( void ) { noImpact = false; }
	void AddGravity( void );
	void Rest( void );
	void Activate( void );
	void PutToRest( void );
	void UpdateClipModels( void );
	void AddPushVelocity( const idVec6 &pushVelocity );
	bool IsPushable( void ) const;
	void SaveState( void );
	void RestoreState( void );
	void SetOrigin( const idVec3 &newOrigin, int id = -1 );
	void SetAxis( const idMat3 &newAxis, int id = -1 );
	void Translate( const idVec3 &translation, int id = -1 );
	void Rotate( const idRotation &rotation, int id = -1 );
	void SetLinearVelocity( const idVec3 &newLinearVelocity, int id = 0 );
	void SetAngularVelocity( const idVec3 &newAngularVelocity, int id = 0 );
	void ClipTranslation( trace_t &results, const idVec3 &translation, const idClipModel *model ) const;
	void ClipRotation( trace_t &results, const idRotation &rotation, const idClipModel *model ) const;
	void SetPushed( int deltaTime );
	const idVec3 &GetPushedLinearVelocity( const int id = 0 ) const;
	const idVec3 &GetPushedAngularVelocity( const int id = 0 ) const;
};

class idPhysics_RigidBody {
public:
	rigidBodyPState_t current, saved;
	idClipModel *clipModel; idEntity *self;
	bool hasMaster, isOrientated, noImpact;
	idPhysics_RigidBody( void ) {
		memset( &current, 0, sizeof( current ) );
		current.atRest = -1;
		current.lastTimeStep = 16;
		current.i.position.Zero();
		current.i.orientation.Identity();
		// the port gives an identity local axis where the constructor of the original leaves the memset zero
		current.localAxis.Identity();
		saved = current;
		clipModel = NULL; self = NULL; hasMaster = false; isOrientated = false; noImpact = false;
	}
	void ClearContacts( void ) {}
	bool EvaluateContacts( void ) { return false; }
	void DisableImpact( void ) { noImpact = true; }
	void EnableImpact( void ) { noImpact = false; }
	bool IsPushable( void ) const;
	void Activate( void );
	void SaveState( void );
	void RestoreState( void );
	void SetOrigin( const idVec3 &newOrigin, int id = -1 );
	void SetAxis( const idMat3 &newAxis, int id = -1 );
	void Translate( const idVec3 &translation, int id = -1 );
	void Rotate( const idRotation &rotation, int id = -1 );
	void SetPushed( int deltaTime );
	const idVec3 &GetPushedLinearVelocity( const int id = 0 ) const;
	const idVec3 &GetPushedAngularVelocity( const int id = 0 ) const;
	void SetMaster( idEntity *master, const bool orientated = true );
};

class idPhysics_Monster {
public:
	monsterPState_t current, saved;
	idClipModel *clipModel; idEntity *self; idEntity *masterEntity;
	float masterYaw; float mass; float invMass; bool noImpact;
	idPhysics_Monster( void ) {
		memset( &current, 0, sizeof( current ) );
		current.atRest = -1;
		saved = current;
		clipModel = NULL; self = NULL; masterEntity = NULL; masterYaw = 0.0f; mass = 100.0f; invMass = 1.0f / mass; noImpact = false;
	}
	void ClearContacts( void ) {}
	bool EvaluateContacts( void ) { return false; }
	bool IsPushable( void ) const;
	void SetMass( float _mass, int id = -1 );
	float GetMass( int id = -1 ) const;
	void Activate( void );
	void SaveState( void );
	void RestoreState( void );
	void SetOrigin( const idVec3 &newOrigin, int id = -1 );
	void SetAxis( const idMat3 &newAxis, int id = -1 );
	void Translate( const idVec3 &translation, int id = -1 );
	void Rotate( const idRotation &rotation, int id = -1 );
	void SetPushed( int deltaTime );
	const idVec3 &GetPushedLinearVelocity( const int id = 0 ) const;
	void SetMaster( idEntity *master, const bool orientated = true );
	void ApplyImpulse( const int id, const idVec3 &point, const idVec3 &impulse );
	void EnableImpact( void );
	void DisableImpact( void );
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
	if ( argc < 3 ) { printf( "usage: harness_pushbody <scenario> <golden>\n" ); return 2; }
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

	idEntity self;
	g_self = &self;
	idClipModel *model = NULL;
	idPhysics_RigidBody *rigid = NULL;
	idPhysics_Monster *monster = NULL;
	idPhysics_AF *af = NULL;
	// the clip model of the pusher of cliptrans and cliprot
	idClipModel pusher;
	pusher.origin.Set( 1.0f, 2.0f, 3.0f );
	pusher.axis = idMat3( 0.0f, 1.0f, 0.0f, -1.0f, 0.0f, 0.0f, 0.0f, 0.0f, 1.0f );
	std::vector<idAFConstraint_BallAndSocketJoint *> joints;

	char buf[4096];
	while ( fgets( buf, sizeof( buf ), in ) ) {
		idStr line( buf );
		line.StripTrailingWhitespace();
		std::vector<idStr> w = Split( line );
		if ( w.empty() || w[0][0] == '#' ) continue;
		fprintf( g_out, "CMD %s\n", line.c_str() );
		const idStr &c = w[0];
		if ( c == "body" ) {
			delete rigid; delete monster; delete model;
			rigid = NULL; monster = NULL; model = NULL;
			// the bodies and the joints of the figure are not freed: a scenario has a few
			af = NULL; joints.clear(); g_sweeps.clear();
			if ( w[1] == "af" ) { af = new idPhysics_AF; af->self = &self; continue; }
			model = new idClipModel;
			if ( w[1] == "rigid" ) { rigid = new idPhysics_RigidBody; rigid->clipModel = model; rigid->self = &self; }
			else { monster = new idPhysics_Monster; monster->clipModel = model; monster->self = &self; }
		}
		else if ( af && c == "afbody" ) {
			idAFBody *b = new idAFBody;
			b->clipModel = new idClipModel; b->clipModel->id = af->bodies.Num(); b->clipMask = I( w[4] );
			b->current->worldOrigin = V( w, 1 ); b->saved = *b->current;
			af->bodies.Append( b );
		}
		else if ( af && c == "afjoint" ) {
			int b2 = I( w[2] );
			idAFConstraint_BallAndSocketJoint *j = new idAFConstraint_BallAndSocketJoint( af->bodies[I( w[1] )], b2 >= 0 ? af->bodies[b2] : NULL );
			j->SetAnchor( V( w, 3 ) );
			af->constraints.Append( j ); joints.push_back( j );
		}
		else if ( af && c == "lock" ) { af->LockWorldConstraints( I( w[1] ) != 0 ); }
		else if ( af && c == "afstart" ) { af->UpdateClipModels(); af->PutToRest(); af->Activate(); }
		else if ( af && c == "velocity" ) { af->SetLinearVelocity( V( w, 2 ), I( w[1] ) ); }
		else if ( af && c == "angvel" ) { af->SetAngularVelocity( V( w, 2 ), I( w[1] ) ); }
		else if ( af && c == "sweep" ) { HSweep s = { F( w[1] ), I( w[2] ), I( w[3] ) }; g_sweeps.push_back( s ); }
		else if ( af && ( c == "cliptrans" || c == "cliprot" ) ) {
			trace_t t;
			memset( &t, 0, sizeof( t ) );
			// what the caller had in the trace: only the fraction is set by the figure
			t.c.entityNum = 77; t.c.id = 5;
			if ( c == "cliptrans" ) { af->ClipTranslation( t, V( w, 1 ), w.size() > 4 && w[4] == "pusher" ? &pusher : NULL ); }
			else { idRotation r( V( w, 1 ), V( w, 4 ), F( w[7] ) ); af->ClipRotation( t, r, w.size() > 8 && w[8] == "pusher" ? &pusher : NULL ); }
			fprintf( g_out, "TRACE %08X %d %d", fb( t.fraction ), t.c.entityNum, t.c.id ); PV( t.endpos ); PM( t.endAxis ); fprintf( g_out, "\n" );
		}
		else if ( af && c == "state" ) {
			fprintf( g_out, "AF %d %d %08X %08X %08X", af->current.atRest, af->IsPushable() ? 1 : 0, fb( af->current.noMoveTime ),
				fb( af->current.activateTime ), fb( af->current.lastTimeStep ) );
			for ( int k = 0; k < 6; k++ ) fprintf( g_out, " %08X", fb( af->current.pushVelocity[k] ) );
			fprintf( g_out, "\n" );
			for ( int i = 0; i < af->bodies.Num(); i++ ) {
				idAFBody *b = af->bodies[i];
				fprintf( g_out, "AFBODY %d", i ); PV( b->current->worldOrigin ); PM( b->current->worldAxis );
				for ( int k = 0; k < 6; k++ ) fprintf( g_out, " %08X", fb( b->current->spatialVelocity[k] ) );
				for ( int k = 0; k < 6; k++ ) fprintf( g_out, " %08X", fb( b->current->externalForce[k] ) );
				PV( b->saved.worldOrigin ); PM( b->saved.worldAxis );
				fprintf( g_out, " clip %d", b->clipModel->GetId() ); PV( b->clipModel->GetOrigin() ); PM( b->clipModel->GetAxis() ); fprintf( g_out, "\n" );
			}
			for ( size_t i = 0; i < joints.size(); i++ ) {
				fprintf( g_out, "JOINT %d", (int) i ); PV( joints[i]->GetAnchor() ); fprintf( g_out, "\n" );
			}
		}
		else if ( af && c == "origin" ) { af->SetOrigin( V( w, 1 ) ); }
		else if ( af && c == "axis" ) { af->SetAxis( M( w, 1 ) ); }
		else if ( af && c == "translate" ) { af->Translate( V( w, 1 ) ); }
		else if ( af && c == "rotate" ) { idRotation r( V( w, 1 ), V( w, 4 ), F( w[7] ) ); af->Rotate( r ); }
		else if ( af && c == "save" ) { af->SaveState(); }
		else if ( af && c == "restore" ) { af->RestoreState(); }
		else if ( af && c == "pushed" ) { af->SetPushed( I( w[1] ) ); }
		else if ( af && c == "noimpact" ) { if ( I( w[1] ) ) af->DisableImpact(); else af->EnableImpact(); }
		else if ( c == "masterpos" ) { self.masterOrigin = V( w, 1 ); self.masterAxis = M( w, 4 ); }
		else if ( c == "master" ) {
			idEntity *master = I( w[1] ) ? &self : NULL;
			if ( rigid ) rigid->SetMaster( master, I( w[2] ) != 0 ); else monster->SetMaster( master, I( w[2] ) != 0 );
		}
		else if ( c == "origin" ) { if ( rigid ) rigid->SetOrigin( V( w, 1 ) ); else monster->SetOrigin( V( w, 1 ) ); }
		else if ( c == "axis" ) { if ( rigid ) rigid->SetAxis( M( w, 1 ) ); else monster->SetAxis( M( w, 1 ) ); }
		else if ( c == "translate" ) { if ( rigid ) rigid->Translate( V( w, 1 ) ); else monster->Translate( V( w, 1 ) ); }
		else if ( c == "rotate" ) {
			idRotation r( V( w, 1 ), V( w, 4 ), F( w[7] ) );
			if ( rigid ) rigid->Rotate( r ); else monster->Rotate( r );
		}
		else if ( c == "save" ) { if ( rigid ) rigid->SaveState(); else monster->SaveState(); }
		else if ( c == "restore" ) { if ( rigid ) rigid->RestoreState(); else monster->RestoreState(); }
		else if ( c == "pushed" ) { if ( rigid ) rigid->SetPushed( I( w[1] ) ); else monster->SetPushed( I( w[1] ) ); }
		else if ( c == "noimpact" ) {
			if ( rigid ) { if ( I( w[1] ) ) rigid->DisableImpact(); else rigid->EnableImpact(); }
			else { if ( I( w[1] ) ) monster->DisableImpact(); else monster->EnableImpact(); }
		}
		else if ( c == "mass" ) { monster->SetMass( F( w[1] ) ); }
		else if ( c == "impulse" ) { monster->ApplyImpulse( 0, vec3_origin, V( w, 1 ) ); }
		else if ( c == "state" ) {
			if ( rigid ) {
				fprintf( g_out, "RIGID %d %d", rigid->current.atRest >= 0 ? 1 : 0, rigid->IsPushable() ? 1 : 0 );
				PV( rigid->current.i.position ); PM( rigid->current.i.orientation ); PV( rigid->current.localOrigin );
				PM( rigid->current.localAxis ); PV( rigid->GetPushedLinearVelocity() ); PV( rigid->GetPushedAngularVelocity() );
			}
			else {
				fprintf( g_out, "MONSTER %d %d", monster->current.atRest >= 0 ? 1 : 0, monster->IsPushable() ? 1 : 0 );
				PV( monster->current.origin ); PV( monster->current.velocity ); PV( monster->current.localOrigin );
				PV( monster->GetPushedLinearVelocity() );
			}
			fprintf( g_out, " clip %d", model->GetId() ); PV( model->GetOrigin() ); PM( model->GetAxis() ); fprintf( g_out, "\n" );
		}
		else { fprintf( g_out, "ERROR unknown command %s\n", c.c_str() ); }
	}
	fclose( g_out );
	fclose( in );
	return 0;
}
