// Issue #255 (Doom 3, the physics of the player): driver of the parity harness of idPhysics_Player. Written for this repository
// (GPL v2 or later). It is linked with the REAL idlib (built as in Tools\Verifica\108, with idMath::Sin, Cos and SinCos as the x87
// instructions, as the view harness) and with the REAL game code that Build-Harness-PhysPlayer.ps1 cuts out of Reference\doom3\neo at
// build time and puts where the @@...@@ markers are (nothing of Doom 3 is stored in the repository):
//   renderer\Material.h       contentsFlags_t, surfaceFlags_t
//   cm\CollisionModel.h       contactType_t
//   game\Game_local.h         MAX_GENTITIES, ENTITYNUM_*, the content masks
//   game\physics\Physics.h    CONTACT_EPSILON
//   game\physics\Physics_Player.h  pmtype_t, waterLevel_t, playerPState_t
//   framework\UsercmdGen.h    usercmd_t, BUTTON_RUN
//   game\Player.h             the influence levels, the powerups
//   game\physics\Physics_Player.cpp  everything from "movement parameters" to the constructor (CmdScale, Accelerate,
//                             SlideMove, Friction, WaterJumpMove, WaterMove, FlyMove, AirMove, WalkMove, DeadMove, NoclipMove,
//                             SpectatorMove, LadderMove, CorrectAllSolid, CheckGround, CheckDuck, CheckLadder, CheckJump,
//                             CheckWaterJump, SetWaterLevel, DropTimers, MovePlayer and the getters) and SetPlayerInput, SetSpeed,
//                             SetMaxStepHeight, SetMaxJumpHeight, SetMovementType, SetKnockBack, SetDebugLevel, Evaluate,
//                             SetOrigin, SetLinearVelocity, GetLinearVelocity, GetPushedLinearVelocity
//   game\physics\Physics_Base.cpp   SetGravity, ClearContacts, AddGroundContacts, AddContactEntitiesForContacts,
//                             ActivateContactEntities, HasGroundContacts, IsOutsideWorld
//   game\physics\Physics_Actor.cpp  SetClipModelAxis, EvaluateContacts, SetMass, GetOrigin, GetAxis
//   game\Player.cpp           idPlayer::CrashLand, idPlayer::AdjustSpeed and the block of idPlayer::Move from "set physics
//                             variables" to SetPlayerInput
// The world is a FAKE written here (and the same in Pascal, Tests\Source\DelphiDoom.Tests.D3Game.FakePlaneWorld.pas): convex
// brushes of planes, an axis aligned box swept against them as in Quake III (the planes moved by the box, a pull back of 0.125),
// one rounding to float per operation (volatile). It is not idClip: it only gives the physics something to walk on.
//
// Usage: harness_physplayer.exe <scenario.scn> <golden.txt>
//
// SCENARIO (one command per line, '#' lines and empty lines skipped, every command echoed as "CMD <line>"):
//   brush <contents> <surfaceflags> <n> nx ny nz d ...   a brush of n planes (outward normals, inside when n.p < d)
//   box <contents> <surfaceflags> min(3) max(3)          a brush of the 6 axial planes (+x -x +y -y +z -z)
//   gravity g(3)                       physicsObj.SetGravity, SetClipModelAxis
//   spawn o(3)                         idPlayer::SetClipModel and the physics of Spawn and SpawnToPoint (no knockback)
//   knockback <ms> | velocity v(3) | angles a(3) | cmd <forward> <right> <up> <buttons>
//   health <n> | spectating 0|1 | noclip 0|1 | cinematic 0|1 | stamina <f> | msec <n>
//   think <n>                          n frames: gameLocal.time += msec, AdjustSpeed, the physics part of idPlayer::Move,
//                                      RunPhysics (Evaluate), CrashLand
// GOLDEN (floats as their bits, %08X):
//   FRAME time origin(3) velocity(3) stepUp type flags mtime walking groundPlane ladder ladderNormal(3) water watertype maxZ
//         contacts hasground contents clipmask
//   SPEED walkspeed crouchspeed bobFrac stamina | LAND soft hard landChange landTime
//   COLLIDE fraction normal(3) endpos(3) entity | SOUND name | DAMAGE name | WARNING text
#include "../idlib/precompiled.h"
#pragma hdrstop
#include "../idlib/math/Simd_Generic.h"
#include <vector>

static FILE *g_out;
static unsigned int fb( float f ) { unsigned int u; memcpy( &u, &f, 4 ); return u; }
static void PV( const idVec3 &v ) { fprintf( g_out, " %08X %08X %08X", fb( v.x ), fb( v.y ), fb( v.z ) ); }

@@DECLARATIONS@@

class HCVar {
public:
	float value;
	HCVar( float v ) : value( v ) {}
	float GetFloat( void ) const { return value; }
	int GetInteger( void ) const { return (int)value; }
	bool GetBool( void ) const { return value != 0.0f; }
	void SetFloat( float v ) { value = v; }
};
// the defaults of SysCvar.cpp
static HCVar pm_jumpheight( 48.0f ), pm_stepsize( 16.0f ), pm_crouchspeed( 80.0f ), pm_walkspeed( 140.0f ), pm_runspeed( 220.0f );
static HCVar pm_noclipspeed( 200.0f ), pm_spectatespeed( 450.0f ), pm_spectatebbox( 32.0f ), pm_usecylinder( 0.0f );
static HCVar pm_stamina( 24.0f ), pm_staminathreshold( 45.0f ), pm_staminarate( 0.75f ), pm_crouchheight( 38.0f );
static HCVar pm_normalheight( 74.0f ), pm_deadheight( 20.0f ), pm_bboxwidth( 32.0f ), g_debugMove( 0.0f );

// a material is only its surface flags here
class HMaterial {
public:
	int surfaceFlags;
	int GetSurfaceFlags( void ) const { return surfaceFlags; }
};
#define idMaterial HMaterial

// contactInfo_t and trace_t of CollisionModel.h
typedef struct {
	contactType_t type; idVec3 point; idVec3 normal; float dist; int contents; const idMaterial *material;
	int modelFeature; int trmFeature; int entityNum; int id;
} contactInfo_t;
typedef struct { float fraction; idVec3 endpos; idMat3 endAxis; contactInfo_t c; } trace_t;

typedef struct { float invMass; idMat3 invInertiaTensor; idVec3 position; idVec3 velocity; } impactInfo_t;

class idEntity {
public:
	idStr name;
	void Collide( const trace_t &collision, const idVec3 &velocity ) {
		fprintf( g_out, "COLLIDE %08X", fb( collision.fraction ) );
		PV( collision.c.normal ); PV( collision.endpos );
		fprintf( g_out, " %d\n", collision.c.entityNum );
	}
	void GetImpactInfo( idEntity *ent, int id, const idVec3 &point, impactInfo_t *info ) { memset( info, 0, sizeof( *info ) ); }
	void ApplyImpulse( idEntity *ent, int id, const idVec3 &point, const idVec3 &impulse ) {}
	void ActivatePhysics( idEntity *ent ) {}
	void AddContactEntity( idEntity *ent ) {}
	void RemoveContactEntity( idEntity *ent ) {}
	void GetMasterPosition( idVec3 &origin, idMat3 &axis ) const { origin.Zero(); axis.Identity(); }
};

template< class type > class idEntityPtr {
public:
	type *p;
	idEntityPtr( void ) : p( NULL ) {}
	idEntityPtr &operator=( type *e ) { p = e; return *this; }
	type *GetEntity( void ) const { return p; }
};

class HClip;

class idClipModel {
public:
	idBounds bounds;
	idVec3 origin;
	idMat3 axis;
	int contents;
	idClipModel( void ) : origin( vec3_origin ), contents( 0 ) { bounds.Zero(); axis.Identity(); }
	const idBounds &GetBounds( void ) const { return bounds; }
	const idVec3 &GetOrigin( void ) const { return origin; }
	const idMat3 &GetAxis( void ) const { return axis; }
	void SetPosition( const idVec3 &newOrigin, const idMat3 &newAxis ) { origin = newOrigin; axis = newAxis; }
	void Link( HClip &clp, idEntity *ent, int newId, const idVec3 &newOrigin, const idMat3 &newAxis ) { origin = newOrigin; axis = newAxis; }
	void Unlink( void ) {}
	void LoadModel( const idTraceModel &trm ) { bounds = trm.bounds; }
	idBounds GetAbsBounds( void ) const { return idBounds( bounds[0] + origin, bounds[1] + origin ); }
	void SetContents( int newContents ) { contents = newContents; }
	int GetContents( void ) const { return contents; }
};

// ---- the fake world: one rounding to float per operation ----
static const float FAKE_EPSILON = 0.125f;

struct HPlane { idVec3 normal; float dist; };
struct HBrush { int contents; HMaterial *material; std::vector<HPlane> planes; };

class HClip {
public:
	std::vector<HBrush> brushes;
	idBounds worldBounds;
	HClip( void ) { worldBounds[0].Set( -65536.0f, -65536.0f, -65536.0f ); worldBounds[1].Set( 65536.0f, 65536.0f, 65536.0f ); }
	const idBounds &GetWorldBounds( void ) const { return worldBounds; }

	static float Dot( const idVec3 &n, const idVec3 &p ) {
		volatile float q1 = n.x * p.x; volatile float q2 = n.y * p.y; volatile float q3 = n.z * p.z;
		volatile float s = q1 + q2; volatile float d = s + q3;
		return d;
	}
	// the distance of the plane moved by the box: the corner of the box that goes deepest
	static float Offset( const HPlane &plane, const idBounds &b ) {
		volatile float ox = plane.normal.x < 0.0f ? b[1].x : b[0].x;
		volatile float oy = plane.normal.y < 0.0f ? b[1].y : b[0].y;
		volatile float oz = plane.normal.z < 0.0f ? b[1].z : b[0].z;
		volatile float p1 = plane.normal.x * ox; volatile float p2 = plane.normal.y * oy; volatile float p3 = plane.normal.z * oz;
		volatile float s = p1 + p2; volatile float off = s + p3;
		volatile float dist = plane.dist - off;
		return dist;
	}
	// 0: no hit, 1: hit at *frac with *plane, 2: starts inside
	static int ClipBrush( const HBrush &brush, const idVec3 &start, const idVec3 &end, const idBounds &b, float *frac, int *hit ) {
		float enterFrac = -1.0f, leaveFrac = 1.0f;
		bool startout = false;
		int hitPlane = -1;
		for ( int i = 0; i < (int)brush.planes.size(); i++ ) {
			volatile float dist = Offset( brush.planes[i], b );
			volatile float ds = Dot( brush.planes[i].normal, start );
			volatile float de = Dot( brush.planes[i].normal, end );
			volatile float d1 = ds - dist;
			volatile float d2 = de - dist;
			if ( d1 > 0.0f ) {
				startout = true;
			}
			if ( d1 > 0.0f && ( d2 >= FAKE_EPSILON || d2 >= d1 ) ) {
				return 0;
			}
			if ( d1 <= 0.0f && d2 <= 0.0f ) {
				continue;
			}
			volatile float den = d1 - d2;
			if ( d1 > d2 ) {
				volatile float num = d1 - FAKE_EPSILON;
				volatile float f = num / den;
				if ( f < 0.0f ) {
					f = 0.0f;
				}
				if ( f > enterFrac ) {
					enterFrac = f;
					hitPlane = i;
				}
			} else {
				volatile float num = d1 + FAKE_EPSILON;
				volatile float f = num / den;
				if ( f > 1.0f ) {
					f = 1.0f;
				}
				if ( f < leaveFrac ) {
					leaveFrac = f;
				}
			}
		}
		if ( !startout ) {
			return 2;
		}
		if ( enterFrac < leaveFrac && enterFrac > -1.0f ) {
			*frac = enterFrac;
			*hit = hitPlane;
			return 1;
		}
		return 0;
	}
	static void EndPos( idVec3 &endpos, const idVec3 &start, const idVec3 &end, float fraction ) {
		for ( int i = 0; i < 3; i++ ) {
			volatile float d = end[i] - start[i]; volatile float m = fraction * d; volatile float e = start[i] + m;
			endpos[i] = e;
		}
	}
	void FillContact( contactInfo_t &c, const HBrush &brush, int plane ) const {
		memset( &c, 0, sizeof( c ) );
		c.type = CONTACT_TRMVERTEX;
		if ( plane >= 0 ) {
			c.normal = brush.planes[plane].normal;
			c.dist = brush.planes[plane].dist;
		}
		c.contents = brush.contents;
		c.material = brush.material;
		c.entityNum = ENTITYNUM_WORLD;
		c.id = 0;
	}
	bool Translation( trace_t &results, const idVec3 &start, const idVec3 &end, const idClipModel *mdl, const idMat3 &trmAxis,
		int contentMask, const idEntity *passEntity ) {
		memset( &results, 0, sizeof( results ) );
		results.fraction = 1.0f;
		results.c.entityNum = ENTITYNUM_NONE;
		for ( int i = 0; i < (int)brushes.size(); i++ ) {
			if ( !( brushes[i].contents & contentMask ) ) {
				continue;
			}
			float f; int plane;
			int r = ClipBrush( brushes[i], start, end, mdl->GetBounds(), &f, &plane );
			if ( r == 2 ) {
				results.fraction = 0.0f;
				FillContact( results.c, brushes[i], -1 );
				break;
			}
			if ( r == 1 && f < results.fraction ) {
				results.fraction = f;
				FillContact( results.c, brushes[i], plane );
			}
		}
		if ( results.fraction >= 1.0f ) {
			results.endpos = end;
		} else {
			EndPos( results.endpos, start, end, results.fraction );
		}
		results.endAxis = trmAxis;
		results.c.point = results.endpos;
		return ( results.fraction < 1.0f );
	}
	int Contents( const idVec3 &start, const idClipModel *mdl, const idMat3 &trmAxis, int contentMask, const idEntity *passEntity ) {
		idBounds b;
		if ( mdl ) {
			b = mdl->GetBounds();
		} else {
			b.Zero();
		}
		int contents = 0;
		for ( int i = 0; i < (int)brushes.size(); i++ ) {
			if ( !( brushes[i].contents & contentMask ) ) {
				continue;
			}
			bool inside = true;
			for ( int j = 0; j < (int)brushes[i].planes.size(); j++ ) {
				volatile float dist = Offset( brushes[i].planes[j], b );
				volatile float ds = Dot( brushes[i].planes[j].normal, start );
				volatile float d = ds - dist;
				if ( d >= 0.0f ) {
					inside = false;
					break;
				}
			}
			if ( inside ) {
				contents |= brushes[i].contents;
			}
		}
		return contents;
	}
	int Contacts( contactInfo_t *contacts, const int maxContacts, const idVec3 &start, const idVec6 &dir, const float depth,
		const idClipModel *mdl, const idMat3 &trmAxis, int contentMask, const idEntity *passEntity ) {
		idVec3 end;
		const idVec3 &d = dir.SubVec3( 0 );
		for ( int i = 0; i < 3; i++ ) {
			volatile float m = depth * d[i]; volatile float e = start[i] + m;
			end[i] = e;
		}
		int num = 0;
		for ( int i = 0; i < (int)brushes.size() && num < maxContacts; i++ ) {
			if ( !( brushes[i].contents & contentMask ) ) {
				continue;
			}
			float f; int plane;
			if ( ClipBrush( brushes[i], start, end, mdl->GetBounds(), &f, &plane ) != 1 ) {
				continue;
			}
			FillContact( contacts[num], brushes[i], plane );
			EndPos( contacts[num].point, start, end, f );
			num++;
		}
		return num;
	}
};

class HPush {
public:
	void InitSavingPushedEntityPositions( void ) {}
	float ClipTranslationalPush( trace_t &results, idEntity *pusher, const int flags, const idVec3 &newOrigin, const idVec3 &translation ) {
		fprintf( g_out, "PUSH not ported\n" );
		exit( 3 );
		return 0.0f;
	}
};

class idGameLocal {
public:
	HClip clip;
	HPush push;
	idEntity *entities[MAX_GENTITIES];
	int time;
	int msec;
	bool isMultiplayer;
	bool isClient;
	bool inCinematic;
	void *camera;
	idGameLocal( void ) : time( 0 ), msec( 16 ), isMultiplayer( false ), isClient( false ), inCinematic( false ), camera( NULL ) {
		memset( entities, 0, sizeof( entities ) );
	}
	void *GetCamera( void ) const { return camera; }
	void Printf( const char *fmt, ... ) {}
	void Warning( const char *fmt, ... ) {
		char buf[1024]; va_list ap; va_start( ap, fmt ); idStr::vsnPrintf( buf, sizeof( buf ), fmt, ap ); va_end( ap );
		fprintf( g_out, "WARNING %s\n", buf );
	}
};
static idGameLocal gameLocal;

class idPhysics_Player {
public:
	// idPhysics_Base
	idEntity *self;
	int clipMask;
	idVec3 gravityVector;
	idVec3 gravityNormal;
	idList<contactInfo_t> contacts;
	idList< idEntityPtr<idEntity> > contactEntities;
	// idPhysics_Actor
	idClipModel *clipModel;
	idMat3 clipModelAxis;
	float mass, invMass;
	idEntity *masterEntity;
	float masterYaw, masterDeltaYaw;
	idEntityPtr<idEntity> groundEntityPtr;
	// idPhysics_Player
	playerPState_t current;
	playerPState_t saved;
	float walkSpeed, crouchSpeed, maxStepHeight, maxJumpHeight;
	int debugLevel;
	usercmd_t command;
	idAngles viewAngles;
	int framemsec;
	float frametime;
	float playerSpeed;
	idVec3 viewForward;
	idVec3 viewRight;
	bool walking;
	bool groundPlane;
	trace_t groundTrace;
	const idMaterial *groundMaterial;
	bool ladder;
	idVec3 ladderNormal;
	waterLevel_t waterLevel;
	int waterType;

	idPhysics_Player( void ) : self( NULL ), clipMask( 0 ), gravityVector( vec3_origin ), gravityNormal( vec3_origin ), clipModel( NULL ),
		mass( 100.0f ), invMass( 0.01f ), masterEntity( NULL ), masterYaw( 0.0f ), masterDeltaYaw( 0.0f ) {
		clipModelAxis.Identity();
		debugLevel = false;
		memset( &current, 0, sizeof( current ) );
		saved = current;
		walkSpeed = 0; crouchSpeed = 0; maxStepHeight = 0; maxJumpHeight = 0;
		memset( &command, 0, sizeof( command ) );
		viewAngles.Zero();
		framemsec = 0; frametime = 0; playerSpeed = 0;
		viewForward.Zero(); viewRight.Zero();
		walking = false; groundPlane = false;
		memset( &groundTrace, 0, sizeof( groundTrace ) );
		groundMaterial = NULL;
		ladder = false; ladderNormal.Zero();
		waterLevel = WATERLEVEL_NONE; waterType = 0;
	}

	// the inline getters of the headers
	const idVec3 &GetGravity( void ) const { return gravityVector; }
	const idVec3 &GetGravityNormal( void ) const { return gravityNormal; }
	void SetClipMask( int mask, int id = -1 ) { clipMask = mask; }
	int GetClipMask( int id = -1 ) const { return clipMask; }
	int GetNumContacts( void ) const { return contacts.Num(); }
	const contactInfo_t &GetContact( int num ) const { return contacts[num]; }
	const idBounds &GetAbsBounds( int id = -1 ) const { static idBounds b; b = clipModel->GetAbsBounds(); return b; }
	void SetContents( int contents, int id = -1 ) { clipModel->SetContents( contents ); }
	int GetContents( int id = -1 ) const { return clipModel->GetContents(); }
	void SetClipModelHarness( idClipModel *model ) { clipModel = model; clipModel->Link( gameLocal.clip, self, 0, clipModel->GetOrigin(), clipModelAxis ); }

	// idPhysics_Base
	void SetGravity( const idVec3 &newGravity );
	void ClearContacts( void );
	void AddGroundContacts( const idClipModel *clipModel );
	void AddContactEntitiesForContacts( void );
	void ActivateContactEntities( void );
	bool HasGroundContacts( void ) const;
	bool IsOutsideWorld( void ) const;
	// idPhysics_Actor
	void SetClipModelAxis( void );
	bool EvaluateContacts( void );
	void SetMass( float mass, int id = -1 );
	const idVec3 &GetOrigin( int id = 0 ) const;
	const idMat3 &GetAxis( int id = 0 ) const;
	// idPhysics_Player
	void SetSpeed( const float newWalkSpeed, const float newCrouchSpeed );
	void SetMaxStepHeight( const float newMaxStepHeight );
	float GetMaxStepHeight( void ) const;
	void SetMaxJumpHeight( const float newMaxJumpHeight );
	void SetMovementType( const pmtype_t type );
	void SetPlayerInput( const usercmd_t &cmd, const idAngles &newViewAngles );
	void SetKnockBack( const int knockBackTime );
	void SetDebugLevel( bool set );
	waterLevel_t GetWaterLevel( void ) const;
	int GetWaterType( void ) const;
	bool HasJumped( void ) const;
	bool HasSteppedUp( void ) const;
	float GetStepUp( void ) const;
	bool IsCrouching( void ) const;
	bool OnLadder( void ) const;
	const idVec3 &PlayerGetOrigin( void ) const;
	bool Evaluate( int timeStepMSec, int endTimeMSec );
	void SetOrigin( const idVec3 &newOrigin, int id = -1 );
	void SetLinearVelocity( const idVec3 &newLinearVelocity, int id = 0 );
	const idVec3 &GetLinearVelocity( int id = 0 ) const;
	const idVec3 &GetPushedLinearVelocity( const int id = 0 ) const;
	float CmdScale( const usercmd_t &cmd ) const;
	void Accelerate( const idVec3 &wishdir, const float wishspeed, const float accel );
	bool SlideMove( bool gravity, bool stepUp, bool stepDown, bool push );
	void Friction( void );
	void WaterJumpMove( void );
	void WaterMove( void );
	void FlyMove( void );
	void AirMove( void );
	void WalkMove( void );
	void DeadMove( void );
	void NoclipMove( void );
	void SpectatorMove( void );
	void LadderMove( void );
	void CorrectAllSolid( trace_t &trace, int contents );
	void CheckGround( void );
	void CheckDuck( void );
	void CheckLadder( void );
	bool CheckJump( void );
	bool CheckWaterJump( void );
	void SetWaterLevel( void );
	void DropTimers( void );
	void MovePlayer( int msec );
};

@@BODIES@@

class idPlayer : public idEntity {
public:
	idPhysics_Player physicsObj;
	bool AI_SOFTLANDING, AI_HARDLANDING;
	int landChange, landTime;
	int pain_debounce_time, pain_delay;
	bool noclip, spectating;
	int health;
	usercmd_t usercmd;
	idAngles viewAngles;
	float stamina, bobFrac;
	int influenceActive;
	void *privateCameraView;
	idPlayer( void ) : AI_SOFTLANDING( false ), AI_HARDLANDING( false ), landChange( 0 ), landTime( 0 ), pain_debounce_time( 0 ),
		pain_delay( 0 ), noclip( false ), spectating( false ), health( 100 ), stamina( 0.0f ), bobFrac( 0.0f ), influenceActive( 0 ),
		privateCameraView( NULL ) {
		memset( &usercmd, 0, sizeof( usercmd ) );
		viewAngles.Zero();
		name = "player1";
	}
	idPhysics_Player *GetPhysics( void ) { return &physicsObj; }
	bool StartSound( const char *soundName, int channel, int soundShaderFlags, bool broadcast, int *length ) {
		fprintf( g_out, "SOUND %s\n", soundName );
		return true;
	}
	void Damage( idEntity *inflictor, idEntity *attacker, const idVec3 &dir, const char *damageDefName, const float damageScale,
		const int location ) {
		fprintf( g_out, "DAMAGE %s\n", damageDefName );
	}
	bool PowerUpActive( int powerup ) const { return false; }
	float PowerUpModifier( int type ) { return 1.0f; }
	void CrashLand( const idVec3 &oldOrigin, const idVec3 &oldVelocity );
	void AdjustSpeed( void );
	void MoveBlock( void );
};

@@PLAYER_BODIES@@

void idPlayer::MoveBlock( void ) {
@@MOVE_BLOCK@@
}

static idPlayer *g_player;
static idClipModel g_clipModel;

static void Spawn( const idVec3 &origin ) {
	idPlayer &p = *g_player;
	idBounds bounds;
	// idPlayer::SetClipModel (not spectating)
	bounds[0].Set( -pm_bboxwidth.GetFloat() * 0.5f, -pm_bboxwidth.GetFloat() * 0.5f, 0 );
	bounds[1].Set( pm_bboxwidth.GetFloat() * 0.5f, pm_bboxwidth.GetFloat() * 0.5f, pm_normalheight.GetFloat() );
	g_clipModel.LoadModel( idTraceModel( bounds ) );
	p.physicsObj.SetClipModelHarness( &g_clipModel );
	p.physicsObj.SetMass( 100.0f );
	p.physicsObj.SetContents( CONTENTS_BODY );
	p.physicsObj.SetClipMask( MASK_PLAYERSOLID );
	p.physicsObj.SetClipModelAxis();
	p.physicsObj.SetLinearVelocity( vec3_origin );
	p.physicsObj.SetOrigin( origin );
	p.stamina = pm_stamina.GetFloat();
}

static void PrintFrame( void ) {
	idPlayer &p = *g_player;
	idPhysics_Player &q = p.physicsObj;
	fprintf( g_out, "SPEED %08X %08X %08X %08X\n", fb( q.walkSpeed ), fb( q.crouchSpeed ), fb( p.bobFrac ), fb( p.stamina ) );
	fprintf( g_out, "FRAME %d", gameLocal.time );
	PV( q.current.origin ); PV( q.current.velocity );
	fprintf( g_out, " %08X %d %d %d %d %d %d", fb( q.current.stepUp ), q.current.movementType, q.current.movementFlags,
		q.current.movementTime, q.walking ? 1 : 0, q.groundPlane ? 1 : 0, q.ladder ? 1 : 0 );
	PV( q.ladderNormal );
	fprintf( g_out, " %d %d %08X %d %d %d %d\n", (int)q.waterLevel, q.waterType, fb( q.clipModel->GetBounds()[1][2] ),
		q.contacts.Num(), q.HasGroundContacts() ? 1 : 0, q.GetContents(), q.GetClipMask() );
	fprintf( g_out, "LAND %d %d %d %d\n", p.AI_SOFTLANDING ? 1 : 0, p.AI_HARDLANDING ? 1 : 0, p.landChange, p.landTime );
}

static void Think( void ) {
	idPlayer &p = *g_player;
	gameLocal.time += gameLocal.msec;
	p.AdjustSpeed();
	// idPlayer::Move: save old origin and velocity for crashlanding
	idVec3 oldOrigin = p.physicsObj.GetOrigin();
	idVec3 oldVelocity = p.physicsObj.GetLinearVelocity();
	p.MoveBlock();
	// RunPhysics
	p.physicsObj.Evaluate( gameLocal.msec, gameLocal.time );
	p.CrashLand( oldOrigin, oldVelocity );
	PrintFrame();
}

int main( int argc, char **argv ) {
	if ( argc < 3 ) {
		return 2;
	}
	static idSIMD_Generic generic;
	SIMDProcessor = &generic;
	Swap_Init();
	idMath::Init();
	idStr::InitMemory();
	idLib::sys = sys;
	idLib::common = common;
	FILE *in = fopen( argv[1], "rb" );
	g_out = fopen( argv[2], "wb" );
	if ( !in || !g_out ) {
		return 2;
	}
	g_player = new idPlayer;
	g_player->physicsObj.self = g_player;
	std::vector<HMaterial *> materials;
	char line[4096];
	while ( fgets( line, sizeof( line ), in ) ) {
		char *e = line + strlen( line );
		while ( e > line && ( e[-1] == '\n' || e[-1] == '\r' || e[-1] == ' ' ) ) {
			*--e = 0;
		}
		if ( !line[0] || line[0] == '#' ) {
			continue;
		}
		fprintf( g_out, "CMD %s\n", line );
		char cmd[64];
		int n = 0;
		if ( sscanf( line, "%63s%n", cmd, &n ) != 1 ) {
			continue;
		}
		const char *a = line + n;
		idPlayer &p = *g_player;
		if ( !strcmp( cmd, "brush" ) || !strcmp( cmd, "box" ) ) {
			HBrush brush;
			int flags, used;
			HMaterial *m = new HMaterial;
			sscanf( a, "%d %d%n", &brush.contents, &flags, &used ); a += used;
			m->surfaceFlags = flags;
			materials.push_back( m );
			brush.material = m;
			if ( !strcmp( cmd, "box" ) ) {
				float b[6];
				sscanf( a, "%f %f %f %f %f %f", &b[0], &b[1], &b[2], &b[3], &b[4], &b[5] );
				HPlane pl;
				pl.normal.Set( 1, 0, 0 ); pl.dist = b[3]; brush.planes.push_back( pl );
				pl.normal.Set( -1, 0, 0 ); pl.dist = -b[0]; brush.planes.push_back( pl );
				pl.normal.Set( 0, 1, 0 ); pl.dist = b[4]; brush.planes.push_back( pl );
				pl.normal.Set( 0, -1, 0 ); pl.dist = -b[1]; brush.planes.push_back( pl );
				pl.normal.Set( 0, 0, 1 ); pl.dist = b[5]; brush.planes.push_back( pl );
				pl.normal.Set( 0, 0, -1 ); pl.dist = -b[2]; brush.planes.push_back( pl );
			} else {
				int count;
				sscanf( a, "%d%n", &count, &used ); a += used;
				for ( int i = 0; i < count; i++ ) {
					HPlane pl;
					sscanf( a, "%f %f %f %f%n", &pl.normal.x, &pl.normal.y, &pl.normal.z, &pl.dist, &used ); a += used;
					brush.planes.push_back( pl );
				}
			}
			gameLocal.clip.brushes.push_back( brush );
		} else if ( !strcmp( cmd, "gravity" ) ) {
			idVec3 g;
			sscanf( a, "%f %f %f", &g.x, &g.y, &g.z );
			p.physicsObj.SetGravity( g );
			if ( p.physicsObj.clipModel ) {
				p.physicsObj.SetClipModelAxis();
			}
		} else if ( !strcmp( cmd, "spawn" ) ) {
			idVec3 o;
			sscanf( a, "%f %f %f", &o.x, &o.y, &o.z );
			Spawn( o );
		} else if ( !strcmp( cmd, "knockback" ) ) {
			p.physicsObj.SetKnockBack( atoi( a ) );
		} else if ( !strcmp( cmd, "velocity" ) ) {
			idVec3 v;
			sscanf( a, "%f %f %f", &v.x, &v.y, &v.z );
			p.physicsObj.SetLinearVelocity( v );
		} else if ( !strcmp( cmd, "angles" ) ) {
			sscanf( a, "%f %f %f", &p.viewAngles.pitch, &p.viewAngles.yaw, &p.viewAngles.roll );
		} else if ( !strcmp( cmd, "cmd" ) ) {
			int f, r, u, b;
			sscanf( a, "%d %d %d %d", &f, &r, &u, &b );
			p.usercmd.forwardmove = (signed char)f; p.usercmd.rightmove = (signed char)r; p.usercmd.upmove = (signed char)u;
			p.usercmd.buttons = (byte)b;
		} else if ( !strcmp( cmd, "health" ) ) {
			p.health = atoi( a );
		} else if ( !strcmp( cmd, "spectating" ) ) {
			p.spectating = atoi( a ) != 0;
		} else if ( !strcmp( cmd, "noclip" ) ) {
			p.noclip = atoi( a ) != 0;
		} else if ( !strcmp( cmd, "cinematic" ) ) {
			gameLocal.inCinematic = atoi( a ) != 0;
		} else if ( !strcmp( cmd, "stamina" ) ) {
			p.stamina = (float)atof( a );
		} else if ( !strcmp( cmd, "msec" ) ) {
			gameLocal.msec = atoi( a );
		} else if ( !strcmp( cmd, "think" ) ) {
			int count = atoi( a );
			for ( int i = 0; i < count; i++ ) {
				Think();
			}
		} else {
			fprintf( g_out, "UNKNOWN %s\n", cmd );
		}
	}
	fclose( in );
	fclose( g_out );
	return 0;
}
