// Issue #255 (Doom 3, phase 8, ninth slice): driver of the parity harness of the damage effects. Written for this repository
// (GPL v2 or later). It is linked with the REAL idlib (built as in Tools\Verifica\108) and with the REAL game code that
// Build-Harness-Damage.ps1 cuts out of Reference\doom3\neo at build time and puts where the @@...@@ markers are (nothing of Doom 3
// is stored in the repository):
//   renderer\Material.h   the surface types and flags (surfTypes_t, surfaceFlags_t)
//   renderer\Model.h      dynamicModel_t, jointHandle_t
//   game\Entity.h         damageEffect_t
//   game\physics\Clip.h   CLIPMODEL_ID_TO_JOINT_HANDLE, JOINT_HANDLE_TO_CLIPMODEL_ID
//   game\Game_local.cpp   idGameLocal::sufaceTypeNames, ProjectDecal, BloodSplat
//   game\Entity.cpp       idEntity::AddDamageEffect, idEntity::ProjectOverlay, idAnimatedEntity::AddDamageEffect (without the
//                         network message of the server), idAnimatedEntity::AddLocalDamageEffect
//   game\Actor.cpp        idActor::GetDefaultSurfaceType
//   game\Projectile.cpp   idProjectile::DefaultDamageEffect
// The entities, the game, the render world, the clip and the declaration manager are fakes with the members the real code uses;
// ProjectOverlay and ProjectDecal are renamed so that the fakes can print the call before the real body runs.
//
// Usage: harness_damage.exe <scenario.scn> <golden.txt>
//
// SCENARIO (one command per line, '#' lines and empty lines skipped, every command echoed as "CMD <line>"):
//   seed <n>                                 gameLocal.random.SetSeed
//   time <ms>                                gameLocal.time
//   def <name> [<key> <value>]...            an entityDef (its dict)
//   clear                                    the spawn arguments of the target are emptied
//   target [<key> <value>]...                spawn arguments of the target
//   kind entity|animated|actor|player        the class of the target
//   mp 0|1                                   gameLocal.isMultiplayer
//   render ox oy oz a00 a01 a02 a10 a11 a12 a20 a21 a22   renderEntity.origin and axis
//   joint <n> ox oy oz a00 ... a22           renderEntity.joints[ n ] (8 joints, identity at start)
//   nojoints                                 renderEntity.joints = NULL
//   model <handle> <cached 0|1>              modelDefHandle and renderEntity.hModel->IsDynamicModel() (DM_CACHED or DM_STATIC)
//   fraction <f>                             what the clip gives BloodSplat: endpos = start + ( end - start ) * f
//   hit <surfaceFlags|-1> <id> px py pz nx ny nz   the collision of the next effects (-1: no material)
//   effect <def> vx vy vz                    target->AddDamageEffect( collision, velocity, def )
//   default <def> vx vy vz                   idProjectile::DefaultDamageEffect( target, def's dict, collision, velocity )
//   overlay ox oy oz dx dy dz <size> <mat>   target->ProjectOverlay
//   splat ox oy oz dx dy dz <size> <mat>     gameLocal.BloodSplat
// GOLDEN (floats as their bits, %08X):
//   SOUND <shader>                                         StartSoundShader of an entity
//   OVERLAY o(3) d(3) size mat                             the virtual ProjectOverlay is called
//   PLANES <handle> p0(4) p1(4) mat                        gameRenderWorld->ProjectOverlay
//   DECAL o(3) d(3) depth parallel size mat angle          idGameLocal::ProjectDecal is called
//   WINDING (x y z s t)*4 o(3) parallel fade mat time      gameRenderWorld->ProjectDecalOntoWorld
//   TRACE s(3) e(3) n v(3)*n                               gameLocal.clip.Translation of BloodSplat (the polygon of the trace model)
//   BLEED joint lo(3) ln(3) particle                       a damageEffect_t added by AddLocalDamageEffect
//   RANDOM <seed>                                          after every effect, overlay and splat
#include "../idlib/precompiled.h"
#pragma hdrstop
#include "../idlib/math/Simd_Generic.h"
#include <vector>

static FILE *g_out;
static unsigned int fb( float f ) { unsigned int u; memcpy( &u, &f, 4 ); return u; }

// the collision stub of 108 has a material and SURF_COLLISION of its own: the real ones get other names here
#define idMaterial HMaterial
#define SURF_COLLISION HSURF_COLLISION
#define declManager hDeclManager
#define gameRenderWorld hGameRenderWorld

@@SURF_TYPES@@

@@MODEL_ENUMS@@

@@CLIP_MACROS@@

class HMaterial {
public:
	idStr name;
	int surfaceFlags;
	const char *GetName( void ) const { return name.c_str(); }
	int GetSurfaceFlags( void ) const { return surfaceFlags; }
	surfTypes_t GetSurfaceType( void ) const { return static_cast<surfTypes_t>( surfaceFlags & SURF_TYPE_MASK ); }
};

struct HSound { idStr name; };
struct HDecl { idStr name; };
#define idSoundShader HSound
#define idDeclParticle HDecl
typedef enum { DECL_PARTICLE = 7 } declType_t;
enum { SND_CHANNEL_BODY = 3 };

class HDeclManager {
public:
	std::vector<HMaterial *> materials;
	std::vector<HSound *> sounds;
	std::vector<HDecl *> decls;
	const HMaterial *FindMaterial( const char *name, bool makeDefault = true ) {
		HMaterial *m = new HMaterial; m->name = name; m->surfaceFlags = 0; materials.push_back( m ); return m;
	}
	const HSound *FindSound( const char *name, bool makeDefault = true ) {
		HSound *s = new HSound; s->name = name; sounds.push_back( s ); return s;
	}
	const HDecl *FindType( declType_t type, const char *name, bool makeDefault = true ) {
		HDecl *d = new HDecl; d->name = name; decls.push_back( d ); return d;
	}
};
static HDeclManager hDeclManagerImpl;
static HDeclManager *hDeclManager = &hDeclManagerImpl;

// trace_t of CollisionModel.h with the members the code reads
struct HContact {
	int type; idVec3 point; idVec3 normal; float dist; int contents; const idMaterial *material; int modelFeature, trmFeature, entityNum, id;
};
typedef struct { float fraction; idVec3 endpos; idMat3 endAxis; HContact c; } trace_t;

// the render world: prints what it is given
class HRenderWorld {
public:
	void ProjectOverlay( int handle, const idPlane localTextureAxis[2], const idMaterial *material ) {
		fprintf( g_out, "PLANES %d %08X %08X %08X %08X %08X %08X %08X %08X %s\n", handle,
			fb( localTextureAxis[0][0] ), fb( localTextureAxis[0][1] ), fb( localTextureAxis[0][2] ), fb( localTextureAxis[0][3] ),
			fb( localTextureAxis[1][0] ), fb( localTextureAxis[1][1] ), fb( localTextureAxis[1][2] ), fb( localTextureAxis[1][3] ),
			material->GetName() );
	}
	void ProjectDecalOntoWorld( const idFixedWinding &winding, const idVec3 &projectionOrigin, const bool parallel, const float fadeDepth,
		const idMaterial *material, const int startTime ) {
		fprintf( g_out, "WINDING" );
		for ( int i = 0; i < winding.GetNumPoints(); i++ ) {
			const idVec5 &p = winding[i];
			fprintf( g_out, " %08X %08X %08X %08X %08X", fb( p.x ), fb( p.y ), fb( p.z ), fb( p.s ), fb( p.t ) );
		}
		fprintf( g_out, " %08X %08X %08X %d %08X %s %d\n", fb( projectionOrigin.x ), fb( projectionOrigin.y ), fb( projectionOrigin.z ),
			parallel ? 1 : 0, fb( fadeDepth ), material->GetName(), startTime );
	}
};
static HRenderWorld hGameRenderWorldImpl;
static HRenderWorld *hGameRenderWorld = &hGameRenderWorldImpl;

class HRenderModel {
public:
	dynamicModel_t kind;
	dynamicModel_t IsDynamicModel( void ) const { return kind; }
};

struct HRenderEntity {
	HRenderModel *hModel;
	idVec3 origin;
	idMat3 axis;
	idJointMat *joints;
};

// the trace model of BloodSplat is the real one; the clip model only keeps it
class idClipModel {
public:
	idTraceModel trm;
	void LoadModel( const idTraceModel &t ) { trm = t; }
};

struct HCVarOn { bool GetBool( void ) const { return true; } };
static HCVarOn hCVarOn;
#define g_decals hCVarOn
#define g_bloodEffects hCVarOn

struct HType { int id; };

class idDeclEntityDef { public: idStr name; idDict dict; };

@@DAMAGE_EFFECT@@

class idEntity {
public:
	static HType Type;
	int kind;
	idDict spawnArgs;
	int modelDefHandle;
	HRenderEntity renderEntity;
	idEntity( void ) : kind( 0 ), modelDefHandle( -1 ) {}
	virtual ~idEntity( void ) {}
	bool IsType( const HType &t ) const { return t.id <= kind; }
	bool StartSoundShader( const idSoundShader *shader, int channel, int soundShaderFlags, bool broadcast, int *length ) {
		fprintf( g_out, "SOUND %s\n", shader->name.c_str() );
		return true;
	}
	void UpdateVisuals( void ) {}
	virtual void AddDamageEffect( const trace_t &collision, const idVec3 &velocity, const char *damageDefName );
	void RealProjectOverlay( const idVec3 &origin, const idVec3 &dir, float size, const char *material );
	virtual void ProjectOverlay( const idVec3 &origin, const idVec3 &dir, float size, const char *material ) {
		fprintf( g_out, "OVERLAY %08X %08X %08X %08X %08X %08X %08X %s\n", fb( origin.x ), fb( origin.y ), fb( origin.z ),
			fb( dir.x ), fb( dir.y ), fb( dir.z ), fb( size ), material );
		RealProjectOverlay( origin, dir, size, material );
	}
};
HType idEntity::Type = { 0 };

class idAnimatedEntity : public idEntity {
public:
	static HType Type;
	damageEffect_t *damageEffects;
	idAnimatedEntity( void ) : damageEffects( NULL ) {}
	virtual void AddDamageEffect( const trace_t &collision, const idVec3 &velocity, const char *damageDefName );
	void AddLocalDamageEffect( jointHandle_t jointNum, const idVec3 &localOrigin, const idVec3 &localNormal, const idVec3 &localDir,
		const idDeclEntityDef *def, const idMaterial *collisionMaterial );
	virtual int GetDefaultSurfaceType( void ) const { return SURFTYPE_METAL; }
};
HType idAnimatedEntity::Type = { 1 };

class idActor : public idAnimatedEntity {
public:
	static HType Type;
	virtual int GetDefaultSurfaceType( void ) const;
};
HType idActor::Type = { 2 };

class idPlayer : public idActor {
public:
	static HType Type;
};
HType idPlayer::Type = { 3 };

class HClip {
public:
	float fraction;
	bool Translation( trace_t &results, const idVec3 &start, const idVec3 &end, const idClipModel *mdl, const idMat3 &trmAxis, int contentMask,
		const idEntity *passEntity ) {
		fprintf( g_out, "TRACE %08X %08X %08X %08X %08X %08X %d", fb( start.x ), fb( start.y ), fb( start.z ), fb( end.x ), fb( end.y ),
			fb( end.z ), mdl->trm.numVerts );
		for ( int i = 0; i < mdl->trm.numVerts; i++ ) {
			fprintf( g_out, " %08X %08X %08X", fb( mdl->trm.verts[i].x ), fb( mdl->trm.verts[i].y ), fb( mdl->trm.verts[i].z ) );
		}
		fprintf( g_out, "\n" );
		memset( &results, 0, sizeof( results ) );
		results.fraction = fraction;
		results.endpos = start + ( end - start ) * fraction;
		return fraction < 1.0f;
	}
};

class idGameLocal {
public:
	static const char *sufaceTypeNames[ MAX_SURFACE_TYPES ];
	idRandom random;
	int time;
	bool isMultiplayer;
	bool isServer;
	bool isClient;
	HClip clip;
	std::vector<idDeclEntityDef *> defs;
	const idDeclEntityDef *FindEntityDef( const char *name, bool makeDefault = true ) const {
		for ( size_t i = 0; i < defs.size(); i++ ) {
			if ( idStr::Icmp( defs[i]->name.c_str(), name ) == 0 ) {
				return defs[i];
			}
		}
		return NULL;
	}
	void RealProjectDecal( const idVec3 &origin, const idVec3 &dir, float depth, bool parallel, float size, const char *material, float angle = 0 );
	void ProjectDecal( const idVec3 &origin, const idVec3 &dir, float depth, bool parallel, float size, const char *material, float angle = 0 ) {
		fprintf( g_out, "DECAL %08X %08X %08X %08X %08X %08X %08X %d %08X %s %08X\n", fb( origin.x ), fb( origin.y ), fb( origin.z ),
			fb( dir.x ), fb( dir.y ), fb( dir.z ), fb( depth ), parallel ? 1 : 0, fb( size ), material, fb( angle ) );
		RealProjectDecal( origin, dir, depth, parallel, size, material, angle );
	}
	void BloodSplat( const idVec3 &origin, const idVec3 &dir, float size, const char *material );
};
static idGameLocal gameLocal;

class idProjectile : public idEntity {
public:
	static void DefaultDamageEffect( idEntity *soundEnt, const idDict &projectileDef, const trace_t &collision, const idVec3 &velocity );
};

// ------------------------------------------------------------------------------------------ the REAL code

@@SURFACE_NAMES@@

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

int main( int argc, char **argv ) {
	if ( argc < 3 ) { printf( "usage: harness_damage <scenario> <golden>\n" ); return 2; }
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

	idEntity entity; idAnimatedEntity animated; idActor actor; idPlayer player;
	animated.kind = 1; actor.kind = 2; player.kind = 3;
	idEntity *targets[4] = { &entity, &animated, &actor, &player };
	idEntity *target = &entity;
	idDict targetArgs;
	HRenderModel renderModel; renderModel.kind = DM_STATIC;
	idJointMat joints[8];
	for ( int i = 0; i < 8; i++ ) { joints[i].SetRotation( mat3_identity ); joints[i].SetTranslation( vec3_origin ); }
	bool hasJoints = true;
	int handle = -1;
	idVec3 renderOrigin = vec3_origin; idMat3 renderAxis = mat3_identity;
	HMaterial hitMaterial; hitMaterial.name = "hitmat"; hitMaterial.surfaceFlags = 0;
	trace_t collision; memset( &collision, 0, sizeof( collision ) );
	gameLocal.time = 0; gameLocal.isMultiplayer = false; gameLocal.isServer = false; gameLocal.isClient = false;
	gameLocal.clip.fraction = 1.0f;
	gameLocal.random.SetSeed( 0 );

	char buf[4096];
	while ( fgets( buf, sizeof( buf ), in ) ) {
		idStr line( buf );
		line.StripTrailingWhitespace();
		std::vector<idStr> w = Split( line );
		if ( w.empty() || w[0][0] == '#' ) continue;
		fprintf( g_out, "CMD %s\n", line.c_str() );
		for ( int i = 0; i < 4; i++ ) {
			targets[i]->spawnArgs = targetArgs;
			targets[i]->modelDefHandle = handle;
			targets[i]->renderEntity.hModel = &renderModel;
			targets[i]->renderEntity.origin = renderOrigin;
			targets[i]->renderEntity.axis = renderAxis;
			targets[i]->renderEntity.joints = hasJoints ? joints : NULL;
		}
		const idStr &c = w[0];
		bool drawn = false;
		if ( c == "seed" ) { gameLocal.random.SetSeed( atoi( w[1].c_str() ) ); }
		else if ( c == "time" ) { gameLocal.time = atoi( w[1].c_str() ); }
		else if ( c == "def" ) {
			idDeclEntityDef *d = new idDeclEntityDef; d->name = w[1];
			for ( size_t i = 2; i + 1 < w.size(); i += 2 ) d->dict.Set( w[i].c_str(), w[i + 1].c_str() );
			gameLocal.defs.push_back( d );
		}
		else if ( c == "clear" ) { targetArgs.Clear(); }
		else if ( c == "target" ) { for ( size_t i = 1; i + 1 < w.size(); i += 2 ) targetArgs.Set( w[i].c_str(), w[i + 1].c_str() ); }
		else if ( c == "kind" ) {
			if ( w[1] == "entity" ) target = &entity; else if ( w[1] == "animated" ) target = &animated;
			else if ( w[1] == "actor" ) target = &actor; else target = &player;
		}
		else if ( c == "mp" ) { gameLocal.isMultiplayer = atoi( w[1].c_str() ) != 0; }
		else if ( c == "render" ) { renderOrigin = V( w, 1 ); renderAxis = M( w, 4 ); }
		else if ( c == "joint" ) { int n = atoi( w[1].c_str() ); joints[n].SetTranslation( V( w, 2 ) ); joints[n].SetRotation( M( w, 5 ) ); }
		else if ( c == "nojoints" ) { hasJoints = false; }
		else if ( c == "model" ) { handle = atoi( w[1].c_str() ); renderModel.kind = atoi( w[2].c_str() ) ? DM_CACHED : DM_STATIC; }
		else if ( c == "fraction" ) { gameLocal.clip.fraction = F( w[1] ); }
		else if ( c == "hit" ) {
			int flags = atoi( w[1].c_str() );
			hitMaterial.surfaceFlags = flags;
			collision.c.material = flags < 0 ? NULL : &hitMaterial;
			collision.c.id = atoi( w[2].c_str() );
			collision.c.point = V( w, 3 );
			collision.c.normal = V( w, 6 );
		}
		else {
			for ( int i = 0; i < 4; i++ ) {
				targets[i]->spawnArgs = targetArgs;
				targets[i]->renderEntity.joints = hasJoints ? joints : NULL;
			}
			if ( c == "effect" ) { target->AddDamageEffect( collision, V( w, 2 ), w[1].c_str() ); }
			else if ( c == "default" ) {
				const idDeclEntityDef *d = gameLocal.FindEntityDef( w[1].c_str(), false );
				idProjectile::DefaultDamageEffect( target, d ? d->dict : idDict(), collision, V( w, 2 ) );
			}
			else if ( c == "overlay" ) { target->ProjectOverlay( V( w, 1 ), V( w, 4 ), F( w[7] ), w[8].c_str() ); }
			else if ( c == "splat" ) { gameLocal.BloodSplat( V( w, 1 ), V( w, 4 ), F( w[7] ), w[8].c_str() ); }
			else { fprintf( g_out, "ERROR unknown command %s\n", c.c_str() ); }
			idAnimatedEntity *a = static_cast<idAnimatedEntity *>( target );
			if ( target->kind >= 1 ) {
				// the wounds added by this command, oldest first
				std::vector<damageEffect_t *> added;
				for ( damageEffect_t *de = a->damageEffects; de; de = de->next ) added.insert( added.begin(), de );
				for ( size_t i = 0; i < added.size(); i++ ) {
					damageEffect_t *de = added[i];
					fprintf( g_out, "BLEED %d %08X %08X %08X %08X %08X %08X %s\n", (int)de->jointNum, fb( de->localOrigin.x ),
						fb( de->localOrigin.y ), fb( de->localOrigin.z ), fb( de->localNormal.x ), fb( de->localNormal.y ), fb( de->localNormal.z ),
						de->type->name.c_str() );
					delete de;
				}
				a->damageEffects = NULL;
			}
			drawn = true;
		}
		if ( drawn ) fprintf( g_out, "RANDOM %d\n", gameLocal.random.GetSeed() );
	}
	fclose( g_out );
	fclose( in );
	return 0;
}
