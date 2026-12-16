// Issue #255 (Doom 3, phase 8, fifth slice): driver of the parity harness of the volume of a light. Written for this repository
// (GPL v2 or later). It is linked with the REAL idlib (built as in Tools\Verifica\108) and with the REAL renderer code that
// Build-Harness-Light.ps1 cuts out of Reference\doom3\neo at build time and puts where the @@...@@ markers are (nothing of Doom 3
// is stored in the repository):
//   Model.h            srfTriangles_t (and what it needs)
//   tr_local.h         class idScreenRect
//   tr_main.cpp        idScreenRect::Clear/AddPoint/Expand, R_AxisToModelMatrix, R_LocalVectorToGlobal, R_LocalPlaneToGlobal,
//                      R_TransformModelToClip, R_TransformClipToDevice, myGlMultMatrix, R_SetViewMatrix, R_SetupProjection,
//                      R_SetupViewFrustum (idMath::SinCos as sinl/cosl, what fsincos gives)
//   tr_trisurf.cpp     R_BoundTriSurf
//   tr_polytope.cpp    R_PolytopeSurface
//   tr_lightrun.cpp    R_SetLightProject, R_SetLightFrustum, R_FreeLightDefFrustum, R_DeriveLightData, R_CreateLightRefs,
//                      WindingCompletelyInsideLight
//   tr_light.cpp       R_ClippedLightScissorRectangle, R_CalcLightScissorRectangle (projected lights)
//   RenderWorld.cpp    idRenderWorldLocal::PointInArea, PushVolumeIntoTree_r, PushVolumeIntoTree
//   RenderWorld_load.cpp  idRenderWorldLocal::CommonChildrenArea_r
//   RenderWorld_portals.cpp  idRenderWorldLocal::PortalIsFoggedOut
// The light, its material, the render world (nodes and areas), the view and the portals are fakes with the members the real
// code reads; R_MakeShadowFrustums is empty (it has its own harness); the cvars have their default values.
//
// Usage: harness_light.exe <scenario.scn> <golden.txt>
//
// SCENARIO ('#' lines and empty lines are skipped; vectors are three floats):
//   point 0|1, parallel 0|1, origin, axis (nine floats), radius, center, target, right, up, start, end   the light
//   fogalpha a                         the alpha of the first stage of the light material (PortalIsFoggedOut)
//   areas n, node a b c d c0 c1        the tree of the world (the nodes in order; no node: no tree)
//   view x y z yaw                     a view (fov 90 x 73.739795, viewport 0 0 639 479), any number
//   winding n x y z ...                a portal winding (WindingCompletelyInsideLight and PortalIsFoggedOut), any number
// GOLDEN (floats as their bits, %08X):
//   PROJECT i a b c d, FRUSTUM i a b c d, ORIGIN x y z, MATRIX 16 floats, POLY numVerts numIndexes, VERT x y z, IDX ...,
//   WINDING i NULL | WINDING i n, P x y z, BOUNDS 6 floats, REF area (in the order of AddLightRefToArea), AREA n,
//   INSIDE i 0|1, VIEW k, VFRUSTUM j a b c d, SCISSOR x1 y1 x2 y2 (projected lights), CLIPPED x1 y1 x2 y2, FOGGED k i 0|1
#include "../idlib/precompiled.h"
#pragma hdrstop
#include "../idlib/math/Simd_Generic.h"
#include <malloc.h>
#include <math.h>

#define srfTriangles_s hSrfTriangles_s
#define srfTriangles_t hSrfTriangles_t

static FILE *g_out;

// ------------------------------------------------------------------------------------------ the renderer types (real)

typedef int glIndex_t;
typedef struct dominantTri_s dominantTri_t;
struct vertCache_s;

@@MODEL_TYPES@@

@@SCREENRECT@@

// ------------------------------------------------------------------------------------------ fakes of the engine

struct HCvar {
	float v;
	bool GetBool( void ) const { return v != 0; }
	int GetInteger( void ) const { return (int)v; }
	float GetFloat( void ) const { return v; }
};
static HCvar r_showUpdates = { 0 };
static HCvar r_useLightPortalFlow = { 1 };
static HCvar r_useNodeCommonChildren = { 1 };
static HCvar r_useClippedLightScissors = { 1 };
static HCvar r_jitter = { 0 };
static HCvar r_znear = { 3 };

class idImage;
class idSoundEmitter;
class idRenderModel;
struct HStage { struct { int registers[4]; } color; };
#define shaderStage_t HStage

class HMaterial {
public:
	bool fogLight;
	float fogAlpha;
	HStage stage;
	idImage *LightFalloffImage( void ) const { return NULL; }
	bool LightCastsShadows( void ) const { return !fogLight; }
	bool IsFogLight( void ) const { return fogLight; }
	int GetNumRegisters( void ) const { return 4; }
	const HStage *GetStage( int index ) const { return &stage; }
	void EvaluateRegisters( float *regs, const float shaderParms[12], const struct viewDef_s *view, idSoundEmitter *sound ) const {
		regs[0] = regs[1] = regs[2] = 1; regs[3] = fogAlpha;
	}
};
static HMaterial g_defaultLight = { false, 1, { { { 0, 1, 2, 3 } } } };
struct HDeclManager { const HMaterial *FindMaterial( const char *name ) { return &g_defaultLight; } };
static HDeclManager g_declManager;
static HDeclManager *g_hDeclManager = &g_declManager;
// the stubs of 108 have their own declManager: the cut code asks this one
#define declManager g_hDeclManager

struct HRenderLight {
	idMat3 axis; idVec3 origin; int suppressLightInViewID; int allowLightInViewID; bool noShadows; bool noSpecular; bool pointLight;
	bool parallel; idVec3 lightRadius; idVec3 lightCenter; idVec3 target; idVec3 right; idVec3 up; idVec3 start; idVec3 end;
	idRenderModel *prelightModel; int lightId; const HMaterial *shader; float shaderParms[12]; idSoundEmitter *referenceSound;
};
#define renderLight_t HRenderLight

class idRenderWorldLocal;
class idRenderEntityLocal;
struct shadowFrustum_t { int numPlanes; idPlane planes[6]; bool makeClippedPlanes; };

class idRenderLightLocal {
public:
	HRenderLight parms;
	idRenderWorldLocal *world;
	int index;
	int areaNum;
	const HMaterial *lightShader;
	idImage *falloffImage;
	idVec3 globalLightOrigin;
	idPlane frustum[6];
	srfTriangles_t *frustumTris;
	idWinding *frustumWindings[6];
	idPlane lightProject[4];
	float modelMatrix[16];
	int numShadowFrustums;
	shadowFrustum_t shadowFrustums[6];
};

struct HPortalArea { int viewCount; };
#define portalArea_t HPortalArea
struct doublePortal_t { idRenderLightLocal *fogLight; };
struct portal_t { idWinding *w; doublePortal_t *doublePortal; };

typedef struct {
	idPlane plane;
	int children[2];
	int commonChildrenArea;
} areaNode_t;
static const int CHILDREN_HAVE_MULTIPLE_AREAS = -2;
static const int AREANUM_SOLID = -1;

class idRenderWorldLocal {
public:
	areaNode_t *areaNodes;
	int numAreaNodes;
	HPortalArea *portalAreas;
	int numPortalAreas;
	int PointInArea( const idVec3 &point ) const;
	int CommonChildrenArea_r( areaNode_t *node );
	void PushVolumeIntoTree_r( idRenderEntityLocal *def, idRenderLightLocal *light, const idSphere *sphere, int numPoints, const idVec3 (*points),
		int nodeNum );
	void PushVolumeIntoTree( idRenderEntityLocal *def, idRenderLightLocal *light, int numPoints, const idVec3 (*points) );
	bool PortalIsFoggedOut( const portal_t *p );
	void AddEntityRefToArea( idRenderEntityLocal *def, HPortalArea *area ) {}
	void AddLightRefToArea( idRenderLightLocal *light, HPortalArea *area ) { fprintf( g_out, "REF %d\n", (int)( area - portalAreas ) ); }
	void FlowLightThroughPortals( idRenderLightLocal *light ) { common->FatalError( "no prelight model in the harness" ); }
};

struct viewEntity_t { float modelMatrix[16]; float modelViewMatrix[16]; };
struct HRenderView { idVec3 vieworg; idMat3 viewaxis; float fov_x, fov_y; bool cramZNear; int viewID; };
struct HFrustum {
	void SetOrigin( const idVec3 & ) {} void SetAxis( const idMat3 & ) {} void SetSize( float, float, float, float ) {}
	void ProjectionBounds( const idBox &, idBounds & ) const { common->FatalError( "no idFrustum in the harness" ); }
};
typedef struct viewDef_s {
	HRenderView renderView;
	float projectionMatrix[16];
	viewEntity_t worldSpace;
	idScreenRect viewport;
	idScreenRect scissor;
	idPlane frustum[5];
	HFrustum viewFrustum;
} viewDef_t;
struct viewLight_t { idRenderLightLocal *lightDef; idScreenRect scissorRect; };

struct HTr { viewDef_t *viewDef; int viewCount; };
static HTr tr;

void *R_StaticAlloc( int bytes ) { return calloc( bytes > 0 ? bytes : 1, 1 ); }
void R_StaticFree( void *data ) { free( data ); }
srfTriangles_t *R_AllocStaticTriSurf( void ) { return (srfTriangles_t *)calloc( 1, sizeof( srfTriangles_t ) ); }
void R_AllocStaticTriSurfVerts( srfTriangles_t *tri, int numVerts ) { tri->verts = (idDrawVert *)calloc( numVerts + 1, sizeof( idDrawVert ) ); }
void R_AllocStaticTriSurfIndexes( srfTriangles_t *tri, int numIndexes ) { tri->indexes = (glIndex_t *)calloc( numIndexes + 1, sizeof( glIndex_t ) ); }
void R_FreeStaticTriSurf( srfTriangles_t *tri ) { if ( tri ) { free( tri->verts ); free( tri->indexes ); free( tri ); } }
void R_MakeShadowFrustums( idRenderLightLocal *light ) {}
srfTriangles_t *R_PolytopeSurface( int numPlanes, const idPlane *planes, idWinding **windings );
int c_clippedLight, c_unclippedLight;
idScreenRect R_ScreenRectFromViewFrustumBounds( const idBounds &bounds ) { idScreenRect r; memset( &r, 0, sizeof( r ) ); return r; }
#define MAX_LIGHT_VERTS 40
#define MAX_POLYTOPE_PLANES 6
const float DEFAULT_FOG_DISTANCE = 500.0f;

#define idMaterial HMaterial

// ------------------------------------------------------------------------------------------ the real code

@@TRMAIN@@

@@TRISURF@@

@@POLYTOPE@@

@@LIGHTRUN@@

@@LIGHT@@

@@WORLD@@

#undef idMaterial

// ------------------------------------------------------------------------------------------ the driver

static unsigned int Bits( float f ) { unsigned int u; memcpy( &u, &f, 4 ); return u; }

static void PrintPlane( const char *tag, int i, const idPlane &p ) {
	fprintf( g_out, "%s %d %08X %08X %08X %08X\n", tag, i, Bits( p[0] ), Bits( p[1] ), Bits( p[2] ), Bits( p[3] ) );
}

static void PrintVec( const char *tag, const idVec3 &v ) {
	fprintf( g_out, "%s %08X %08X %08X\n", tag, Bits( v[0] ), Bits( v[1] ), Bits( v[2] ) );
}

static void PrintRect( const char *tag, const idScreenRect &r ) {
	fprintf( g_out, "%s %d %d %d %d\n", tag, r.x1, r.y1, r.x2, r.y2 );
}

static bool ReadVec( const char *line, const char *key, idVec3 &v ) {
	char fmt[64];
	sprintf( fmt, "%s %%f %%f %%f", key );
	return sscanf( line, fmt, &v[0], &v[1], &v[2] ) == 3;
}

int main( int argc, char **argv ) {
	if ( argc < 3 ) {
		printf( "usage: harness_light <scenario.scn> <golden.txt>\n" );
		return 2;
	}
	static idSIMD_Generic generic;
	SIMDProcessor = &generic;
	idMath::Init();

	FILE *in = fopen( argv[1], "rt" );
	if ( in == NULL ) {
		printf( "cannot open %s\n", argv[1] );
		return 2;
	}
	g_out = fopen( argv[2], "wt" );
	if ( g_out == NULL ) {
		printf( "cannot write %s\n", argv[2] );
		return 2;
	}

	static idRenderLightLocal light;
	memset( &light, 0, sizeof( light ) );
	light.parms.axis.Identity();
	HMaterial lightShader = { false, 1, { { { 0, 1, 2, 3 } } } };
	static areaNode_t nodes[64];
	int numNodes = 0;
	int numAreas = 0;
	static idVec4 views[16];
	int numViews = 0;
	static idWinding *windings[16];
	int numWindings = 0;

	char line[2048];
	while ( fgets( line, sizeof( line ), in ) != NULL ) {
		int i1;
		float a, b, c, d, e, f, g, h, k;
		if ( line[0] == '#' || line[0] == '\n' || line[0] == '\r' || line[0] == 0 ) {
			continue;
		}
		if ( sscanf( line, "point %d", &i1 ) == 1 ) {
			light.parms.pointLight = i1 != 0;
		} else if ( sscanf( line, "parallel %d", &i1 ) == 1 ) {
			light.parms.parallel = i1 != 0;
		} else if ( sscanf( line, "fogalpha %f", &a ) == 1 ) {
			lightShader.fogLight = true;
			lightShader.fogAlpha = a;
		} else if ( sscanf( line, "axis %f %f %f %f %f %f %f %f %f", &a, &b, &c, &d, &e, &f, &g, &h, &k ) == 9 ) {
			light.parms.axis = idMat3( a, b, c, d, e, f, g, h, k );
		} else if ( ReadVec( line, "origin", light.parms.origin ) || ReadVec( line, "radius", light.parms.lightRadius ) ||
			ReadVec( line, "center", light.parms.lightCenter ) || ReadVec( line, "target", light.parms.target ) ||
			ReadVec( line, "right", light.parms.right ) || ReadVec( line, "up", light.parms.up ) ||
			ReadVec( line, "start", light.parms.start ) || ReadVec( line, "end", light.parms.end ) ) {
		} else if ( sscanf( line, "areas %d", &i1 ) == 1 ) {
			numAreas = i1;
		} else if ( sscanf( line, "node %f %f %f %f %d %d", &a, &b, &c, &d, &nodes[numNodes].children[0], &nodes[numNodes].children[1] ) == 6 ) {
			nodes[numNodes].plane = idPlane( a, b, c, d );
			numNodes++;
		} else if ( sscanf( line, "view %f %f %f %f", &a, &b, &c, &d ) == 4 ) {
			views[numViews++] = idVec4( a, b, c, d );
		} else if ( sscanf( line, "winding %d", &i1 ) == 1 ) {
			idWinding *w = new idWinding( i1 );
			const char *p = strchr( line, ' ' ) + 1;
			p = strchr( p, ' ' );
			for ( int j = 0; j < i1; j++ ) {
				idVec3 v;
				int used = 0;
				sscanf( p, " %f %f %f%n", &v[0], &v[1], &v[2], &used );
				p += used;
				w->AddPoint( v );
			}
			windings[numWindings++] = w;
		} else {
			printf( "bad line: %s", line );
			return 2;
		}
	}
	fclose( in );

	// the world
	static idRenderWorldLocal world;
	static HPortalArea areas[64];
	world.areaNodes = numNodes > 0 ? nodes : NULL;
	world.numAreaNodes = numNodes;
	world.portalAreas = areas;
	world.numPortalAreas = numAreas;
	if ( numNodes > 0 ) {
		world.CommonChildrenArea_r( &nodes[0] );
	}

	// the light: R_DeriveLightData and R_CreateLightRefs as UpdateLightDef calls them
	light.parms.shader = &lightShader;
	light.world = &world;
	R_DeriveLightData( &light );
	for ( int i = 0; i < 4; i++ ) {
		PrintPlane( "PROJECT", i, light.lightProject[i] );
	}
	for ( int i = 0; i < 6; i++ ) {
		PrintPlane( "FRUSTUM", i, light.frustum[i] );
	}
	PrintVec( "ORIGIN", light.globalLightOrigin );
	fprintf( g_out, "MATRIX" );
	for ( int i = 0; i < 16; i++ ) {
		fprintf( g_out, " %08X", Bits( light.modelMatrix[i] ) );
	}
	fprintf( g_out, "\n" );
	const srfTriangles_t *tri = light.frustumTris;
	fprintf( g_out, "POLY %d %d\n", tri->numVerts, tri->numIndexes );
	for ( int i = 0; i < tri->numVerts; i++ ) {
		PrintVec( "VERT", tri->verts[i].xyz );
	}
	fprintf( g_out, "IDX" );
	for ( int i = 0; i < tri->numIndexes; i++ ) {
		fprintf( g_out, " %d", tri->indexes[i] );
	}
	fprintf( g_out, "\n" );
	for ( int i = 0; i < 6; i++ ) {
		if ( light.frustumWindings[i] == NULL ) {
			fprintf( g_out, "WINDING %d NULL\n", i );
			continue;
		}
		fprintf( g_out, "WINDING %d %d\n", i, light.frustumWindings[i]->GetNumPoints() );
		for ( int j = 0; j < light.frustumWindings[i]->GetNumPoints(); j++ ) {
			PrintVec( "P", ( *light.frustumWindings[i] )[j].ToVec3() );
		}
	}
	fprintf( g_out, "BOUNDS %08X %08X %08X %08X %08X %08X\n", Bits( tri->bounds[0][0] ), Bits( tri->bounds[0][1] ), Bits( tri->bounds[0][2] ),
		Bits( tri->bounds[1][0] ), Bits( tri->bounds[1][1] ), Bits( tri->bounds[1][2] ) );
	R_CreateLightRefs( &light );
	fprintf( g_out, "AREA %d\n", light.areaNum );
	for ( int i = 0; i < numWindings; i++ ) {
		fprintf( g_out, "INSIDE %d %d\n", i, WindingCompletelyInsideLight( windings[i], &light ) ? 1 : 0 );
	}

	// the views
	for ( int v = 0; v < numViews; v++ ) {
		static viewDef_t viewDef;
		memset( &viewDef, 0, sizeof( viewDef ) );
		viewDef.renderView.vieworg = views[v].ToVec3();
		float yaw = DEG2RAD( views[v][3] );
		float s = (float)sinl( yaw ), c = (float)cosl( yaw );
		viewDef.renderView.viewaxis = idMat3( c, s, 0, -s, c, 0, 0, 0, 1 );
		viewDef.renderView.fov_x = 90;
		viewDef.renderView.fov_y = 73.739795f;
		viewDef.viewport.x1 = 0; viewDef.viewport.y1 = 0; viewDef.viewport.x2 = 639; viewDef.viewport.y2 = 479;
		viewDef.scissor.x1 = 0; viewDef.scissor.y1 = 0; viewDef.scissor.x2 = 639; viewDef.scissor.y2 = 479;
		tr.viewDef = &viewDef;
		R_SetViewMatrix( &viewDef );
		R_SetupProjection();
		R_SetupViewFrustum();
		fprintf( g_out, "VIEW %d\n", v );
		for ( int i = 0; i < 5; i++ ) {
			PrintPlane( "VFRUSTUM", i, viewDef.frustum[i] );
		}
		viewLight_t vLight;
		vLight.lightDef = &light;
		if ( !light.parms.pointLight ) {
			PrintRect( "SCISSOR", R_CalcLightScissorRectangle( &vLight ) );
		}
		PrintRect( "CLIPPED", R_ClippedLightScissorRectangle( &vLight ) );
		for ( int i = 0; i < numWindings; i++ ) {
			doublePortal_t dp = { &light };
			portal_t p = { windings[i], &dp };
			fprintf( g_out, "FOGGED %d %d %d\n", v, i, world.PortalIsFoggedOut( &p ) ? 1 : 0 );
		}
	}

	fclose( g_out );
	return 0;
}
