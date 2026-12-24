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
// The clip model, the entity (its master position and BecomeActive) and the contacts are fakes: the clip model keeps what the last
// Link gave it, BecomeActive writes ACTIVE.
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
// GOLDEN (floats as their bits, %08X):
//   ACTIVE                                       self->BecomeActive( TH_PHYSICS )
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

class idClip {};
class idGameLocal { public: idClip clip; };
static idGameLocal gameLocal;

class idEntity {
public:
	idVec3 masterOrigin; idMat3 masterAxis;
	idEntity( void ) : masterOrigin( vec3_origin ), masterAxis( mat3_identity ) {}
	void BecomeActive( int flags ) { fprintf( g_out, "ACTIVE\n" ); }
	bool GetMasterPosition( idVec3 &o, idMat3 &a ) const { o = masterOrigin; a = masterAxis; return true; }
};

class idClipModel {
public:
	int id; idVec3 origin; idMat3 axis;
	idClipModel( void ) : id( 0 ), origin( vec3_origin ), axis( mat3_identity ) {}
	const idVec3 &GetOrigin( void ) const { return origin; }
	const idMat3 &GetAxis( void ) const { return axis; }
	int GetId( void ) const { return id; }
	void Link( idClip &clp, idEntity *ent, int newId, const idVec3 &newOrigin, const idMat3 &newAxis, int renderModelHandle = -1 ) {
		id = newId; origin = newOrigin; axis = newAxis;
	}
};

@@DECLARATIONS@@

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
	idClipModel *model = NULL;
	idPhysics_RigidBody *rigid = NULL;
	idPhysics_Monster *monster = NULL;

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
			rigid = NULL; monster = NULL;
			model = new idClipModel;
			if ( w[1] == "rigid" ) { rigid = new idPhysics_RigidBody; rigid->clipModel = model; rigid->self = &self; }
			else { monster = new idPhysics_Monster; monster->clipModel = model; monster->self = &self; }
		}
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
