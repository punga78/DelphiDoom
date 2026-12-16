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
//   RenderWorld_portals.cpp  idRenderWorldLocal::PortalIsFoggedOut, portalStack_t, MAX_PORTAL_PLANES,
//                      FloodLightThroughArea_r, FlowLightThroughPortals (sixth slice: the flow of a light with a prelight model)
//   RenderWorld_load.cpp  idRenderWorldLocal::ParseInterAreaPortals, ParseNodes (sixth slice, for 'proc')
// The light, its material, the render world (nodes and areas), the view and the portals are fakes with the members the real
// code reads; R_MakeShadowFrustums is empty (it has its own harness); the cvars have their default values. The parsing of a
// .proc around the cut functions (skipping the models, as InitFromMap reads the tokens) is written here.
//
// Usage: harness_light.exe <scenario.scn> <golden.txt>
//
// SCENARIO ('#' lines and empty lines are skipped; vectors are three floats):
//   point 0|1, parallel 0|1, origin, axis (nine floats), radius, center, target, right, up, start, end   the light
//   fogalpha a                         the alpha of the first stage of the light material (PortalIsFoggedOut)
//   prelight 0|1                       the light has a prelight model (R_CreateLightRefs then flows through the portals)
//   casts 0|1                          the light material casts shadows (default 1; a fog light never does)
//   light                              (sixth slice) starts a new light: from then on only LIGHT, AREA and REF are written
//   areas n, node a b c d c0 c1        the tree of the world (the nodes in order; no node: no tree)
//   proc <file>                        the nodes and the portals of a .proc (relative to the scenario, or absolute)
//   view x y z yaw                     a view (fov 90 x 73.739795, viewport 0 0 639 479), any number
//   winding n x y z ...                a portal winding (WindingCompletelyInsideLight and PortalIsFoggedOut), any number
// GOLDEN (floats as their bits, %08X):
//   PROJECT i a b c d, FRUSTUM i a b c d, ORIGIN x y z, MATRIX 16 floats, POLY numVerts numIndexes, VERT x y z, IDX ...,
//   WINDING i NULL | WINDING i n, P x y z, BOUNDS 6 floats, REF area (in the order of AddLightRefToArea), AREA n,
//   INSIDE i 0|1, VIEW k, VFRUSTUM j a b c d, SCISSOR x1 y1 x2 y2 (projected lights), CLIPPED x1 y1 x2 y2, FOGGED k i 0|1
//   with 'light' lines: LIGHT k, REF area ..., AREA n for every light in order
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
	bool noShadows;
	idImage *LightFalloffImage( void ) const { return NULL; }
	bool LightCastsShadows( void ) const { return !fogLight && !noShadows; }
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

struct doublePortal_t;
struct portal_t { int intoArea; idWinding *w; idPlane plane; portal_t *next; doublePortal_t *doublePortal; };
struct doublePortal_t { portal_t *portals[2]; idRenderLightLocal *fogLight; };
struct HPortalArea { int viewCount; portal_t *portals; };
#define portalArea_t HPortalArea
@@PORTALSTACK@@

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
	idScreenRect *areaScreenRect;
	int numInterAreaPortals;
	doublePortal_t *doublePortals;
	void SetupAreaRefs( void ) {}
	void ParseInterAreaPortals( idLexer *src );
	void ParseNodes( idLexer *src );
	void FloodLightThroughArea_r( idRenderLightLocal *light, int areaNum, const struct portalStack_s *ps );
	void FlowLightThroughPortals( idRenderLightLocal *light );
	int PointInArea( const idVec3 &point ) const;
	int CommonChildrenArea_r( areaNode_t *node );
	void PushVolumeIntoTree_r( idRenderEntityLocal *def, idRenderLightLocal *light, const idSphere *sphere, int numPoints, const idVec3 (*points),
		int nodeNum );
	void PushVolumeIntoTree( idRenderEntityLocal *def, idRenderLightLocal *light, int numPoints, const idVec3 (*points) );
	bool PortalIsFoggedOut( const portal_t *p );
	void AddEntityRefToArea( idRenderEntityLocal *def, HPortalArea *area ) {}
	void AddLightRefToArea( idRenderLightLocal *light, HPortalArea *area ) { fprintf( g_out, "REF %d\n", (int)( area - portalAreas ) ); }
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
void *R_ClearedStaticAlloc( int bytes ) { return calloc( bytes > 0 ? bytes : 1, 1 ); }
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
	// the lexer of the .proc wants these (as the driver of Tools\Verifica\108)
	Swap_Init();
	idStr::InitMemory();
	idLib::sys = sys;
	idLib::common = common;
	idLib::fileSystem = fileSystem;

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

	// the lights: one, or one per 'light' line
	const int MAX_HARNESS_LIGHTS = 1024;
	static idRenderLightLocal lights[MAX_HARNESS_LIGHTS];
	static HMaterial lightShaders[MAX_HARNESS_LIGHTS];
	int numLights = 1;
	bool lightLines = false;
	memset( lights, 0, sizeof( lights ) );
	for ( int i = 0; i < MAX_HARNESS_LIGHTS; i++ ) {
		lights[i].parms.axis.Identity();
		HMaterial m = { false, 1, { { { 0, 1, 2, 3 } } }, false };
		lightShaders[i] = m;
	}
	idRenderLightLocal &light = lights[0];
	HMaterial &lightShader = lightShaders[0];
	static char procPath[1024];
	procPath[0] = 0;
	static areaNode_t nodes[64];
	int numNodes = 0;
	int numAreas = 0;
	static idVec4 views[16];
	int numViews = 0;
	static idWinding *windings[16];
	int numWindings = 0;

	idRenderLightLocal *cur = &lights[0];
	HMaterial *curShader = &lightShaders[0];
	char line[2048];
	while ( fgets( line, sizeof( line ), in ) != NULL ) {
		int i1;
		float a, b, c, d, e, f, g, h, k;
		if ( line[0] == '#' || line[0] == '\n' || line[0] == '\r' || line[0] == 0 ) {
			continue;
		}
		// the idlib forbids strncmp
		if ( memcmp( line, "light", 5 ) == 0 && ( line[5] == '\n' || line[5] == '\r' || line[5] == 0 || line[5] == ' ' ) ) {
			if ( lightLines ) {
				if ( numLights == MAX_HARNESS_LIGHTS ) {
					printf( "too many lights\n" );
					return 2;
				}
				numLights++;
			}
			lightLines = true;
			cur = &lights[numLights - 1];
			curShader = &lightShaders[numLights - 1];
		} else if ( sscanf( line, "point %d", &i1 ) == 1 ) {
			cur->parms.pointLight = i1 != 0;
		} else if ( sscanf( line, "parallel %d", &i1 ) == 1 ) {
			cur->parms.parallel = i1 != 0;
		} else if ( sscanf( line, "prelight %d", &i1 ) == 1 ) {
			// any model will do: R_CreateLightRefs only tests it
			cur->parms.prelightModel = i1 != 0 ? (idRenderModel *)&lightShaders[0] : NULL;
		} else if ( sscanf( line, "casts %d", &i1 ) == 1 ) {
			curShader->noShadows = i1 == 0;
		} else if ( sscanf( line, "fogalpha %f", &a ) == 1 ) {
			curShader->fogLight = true;
			curShader->fogAlpha = a;
		} else if ( sscanf( line, "axis %f %f %f %f %f %f %f %f %f", &a, &b, &c, &d, &e, &f, &g, &h, &k ) == 9 ) {
			cur->parms.axis = idMat3( a, b, c, d, e, f, g, h, k );
		} else if ( ReadVec( line, "origin", cur->parms.origin ) || ReadVec( line, "radius", cur->parms.lightRadius ) ||
			ReadVec( line, "center", cur->parms.lightCenter ) || ReadVec( line, "target", cur->parms.target ) ||
			ReadVec( line, "right", cur->parms.right ) || ReadVec( line, "up", cur->parms.up ) ||
			ReadVec( line, "start", cur->parms.start ) || ReadVec( line, "end", cur->parms.end ) ) {
		} else if ( memcmp( line, "proc ", 5 ) == 0 ) {
			const char *p = line + 5;
			int n = (int)strcspn( p, "\r\n" );
			if ( p[0] == '\\' || p[1] == ':' ) {
				sprintf( procPath, "%.*s", n, p );
			} else {
				// relative to the scenario
				const char *slash = strrchr( argv[1], '\\' );
				int dirLen = slash != NULL ? (int)( slash - argv[1] + 1 ) : 0;
				sprintf( procPath, "%.*s%.*s", dirLen, argv[1], n, p );
			}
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
	if ( procPath[0] != 0 ) {
		// the nodes and the portals of a .proc, read as InitFromMap reads the tokens (the models are skipped)
		FILE *pf = fopen( procPath, "rb" );
		if ( pf == NULL ) {
			printf( "cannot open %s\n", procPath );
			return 2;
		}
		fseek( pf, 0, SEEK_END );
		int length = (int)ftell( pf );
		fseek( pf, 0, SEEK_SET );
		char *text = (char *)malloc( length + 1 );
		fread( text, 1, length, pf );
		text[length] = 0;
		fclose( pf );
		idLexer *src = new idLexer( LEXFL_NOSTRINGCONCAT | LEXFL_NODOLLARPRECOMPILE );
		src->LoadMemory( text, length, procPath );
		idToken token;
		src->ReadToken( &token );
		while ( src->ReadToken( &token ) ) {
			if ( token == "model" || token == "shadowModel" ) {
				src->SkipBracedSection( true );
			} else if ( token == "interAreaPortals" ) {
				world.ParseInterAreaPortals( src );
			} else if ( token == "nodes" ) {
				world.ParseNodes( src );
			} else {
				printf( "bad token %s\n", token.c_str() );
				return 2;
			}
		}
		delete src;
		free( text );
		if ( world.numAreaNodes > 0 ) {
			world.CommonChildrenArea_r( &world.areaNodes[0] );
		}
	} else if ( numNodes > 0 ) {
		world.CommonChildrenArea_r( &nodes[0] );
	}

	if ( lightLines ) {
		// the area references of every light, as UpdateLightDef makes them
		for ( int l = 0; l < numLights; l++ ) {
			lights[l].parms.shader = &lightShaders[l];
			lights[l].world = &world;
			lights[l].index = l;
			R_DeriveLightData( &lights[l] );
			fprintf( g_out, "LIGHT %d\n", l );
			R_CreateLightRefs( &lights[l] );
			fprintf( g_out, "AREA %d\n", lights[l].areaNum );
		}
		fclose( g_out );
		return 0;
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
			doublePortal_t dp;
			memset( &dp, 0, sizeof( dp ) );
			dp.fogLight = &light;
			portal_t p;
			memset( &p, 0, sizeof( p ) );
			p.w = windings[i];
			p.doublePortal = &dp;
			fprintf( g_out, "FOGGED %d %d %d\n", v, i, world.PortalIsFoggedOut( &p ) ? 1 : 0 );
		}
	}

	fclose( g_out );
	return 0;
}
