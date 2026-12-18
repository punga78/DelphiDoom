// Issue #255 (Doom 3, phase 8, third slice): driver of the parity harness of the light and shadow geometry. Written for this
// repository (GPL v2 or later). It is linked with the REAL idlib (built as in Tools\Verifica\108) and with the REAL renderer code
// that Build-Harness-Shadow.ps1 cuts out of Reference\doom3\neo at build time and puts where the @@...@@ markers are (nothing of
// Doom 3 is stored in the repository):
//   Model.h        silEdge_t, lightingCache_t, shadowCache_t, SHADOW_CAP_INFINITE, srfTriangles_t
//   Interaction.h  LIGHT_TRIS_DEFERRED, LIGHT_CULL_ALL_FRONT, LIGHT_CLIP_EPSILON, srfCullInfo_t
//   tr_local.h     shadowFrustum_t, shadowGen_t, optimizedShadow_t
//   tr_main.cpp    R_AxisToModelMatrix, R_GlobalPointToLocal, R_GlobalPlaneToLocal, (fifth slice) R_LocalVectorToGlobal,
//                  R_LocalPlaneToGlobal
//   tr_lightrun.cpp (fifth slice) R_SetLightFrustum: the planes of the light in the order of the original (-x -y +x +y -z +z)
//   tr_trisurf.cpp R_BoundTriSurf, R_CreateSilRemap, R_CreateSilIndexes, R_DeriveFacePlanes, R_DefineEdge, SilEdgeSort,
//                  R_IdentifySilEdges, R_RemoveDegenerateTriangles
//   Interaction.cpp R_CalcInteractionFacing, R_CalcInteractionCullBits, R_FreeInteractionCullInfo, R_ChopWinding,
//                  R_ClipTriangleToLight, R_CreateLightTris
//   tr_stencilshadow.cpp and tr_turboshadow.cpp, whole
//   (fourth slice) tr_local.h deformInfo_t; tr_trisurf.cpp R_RangeCheckIndexes, R_CreateDupVerts, R_FaceNegativePolarity,
//                  tangentVert_t, R_DuplicateMirroredVertexes, R_BuildDeformInfo
// The light, the entity and the material are fakes with the members the real code reads; the cvars have their default values.
//
// Usage: harness_shadow.exe <scenario.scn> <golden.txt>
//
// SCENARIO ('#' lines and empty lines are skipped):
//   light ox oy oz rx ry rz cx cy cz   a point light with the identity axis: origin, radius, center
//   entity ox oy oz q                  the entity origin and q quarter turns about z (0..3)
//   backfaces 0|1                      the material receives lighting on its back sides (MF_NOSELFSHADOW or MF_NOSHADOWS)
//   reverse 0|1                        R_ReverseTriangles before the cleanup (the back side surface of FinishSurfaces)
//   deform 0|1                         a deformed surface (an MD5 mesh): R_BuildDeformInfo on the 'v' vertexes (the reference
//                                      pose), then the surface of idMD5Mesh::UpdateSurface with the 'p' positions (the pose)
//   v x y z s t                        a vertex
//   p x y z                            the position of a vertex in the pose (deform 1; one for every 'v', in order)
//   t a b c                            a triangle
// GOLDEN (floats as their bits, %08X; a byte array as one character per byte):
//   DEFORM <numSourceVerts> <numOutputVerts> <numIndexes> <numSilEdges> <numMirroredVerts> <numDupVerts>, MIRROR ..., DUP ...
//                                      (deform 1 only, before CLEAN)
//   CLEAN <numVerts> <numIndexes> <numSilEdges> <perfectHull>, IDX ..., SIL ..., EDGE p1 p2 v1 v2, BOUNDS 6 floats
//   FRUSTUM <n> <numPlanes> <makeClippedPlanes> 24 floats       R_MakeShadowFrustums
//   FACING <bytes>, CULLBITS ALL | CULLBITS <bytes>              on a fresh srfCullInfo_t
//   LIGHT NULL | LIGHT <numIndexes> BOUNDS 6 floats, IDX ...       R_CreateLightTris on a fresh srfCullInfo_t
//   VPTURBO / CPUTURBO / STATIC NULL | <name> <numVerts> <numIndexes> <noCaps> <noFrontCaps> <capBits>, VERT 4 floats, IDX ...
//   DEFERRED: VPTURBO then R_CreateLightTris on the same srfCullInfo_t (the facing the shadow changed), FACING after the shadow
#include "../idlib/precompiled.h"
#pragma hdrstop
#include "../idlib/math/Simd_Generic.h"
#include <vector>

// the collision harness of 108 has a reduced srfTriangles_t of its own: the real one gets another name here
#define srfTriangles_s hSrfTriangles_s
#define srfTriangles_t hSrfTriangles_t

static FILE *g_out;

// ------------------------------------------------------------------------------------------ the renderer types (real)

typedef int glIndex_t;
typedef struct dominantTri_s dominantTri_t;
struct vertCache_s;

@@MODEL_TYPES@@

@@INTERACTION_TYPES@@

@@TRLOCAL_TYPES@@

@@DEFORM_TYPES@@

// ------------------------------------------------------------------------------------------ fakes of the engine

struct HCvar { int v; bool GetBool( void ) const { return v != 0; } };
static HCvar r_shadows = { 1 };
static HCvar r_useTurboShadow = { 1 };
static HCvar r_useShadowVertexProgram = { 1 };
static HCvar r_useShadowProjectedCull = { 1 };
static HCvar r_lightAllBackFaces = { 0 };
static HCvar r_usePreciseTriangleInteractions = { 0 };
static HCvar r_useSilRemap = { 1 };

struct HPerformanceCounters { int c_createLightTris; int c_createShadowVolumes; int c_tangentIndexes; };
struct HTr { HPerformanceCounters pc; bool backEndRendererHasVertexPrograms; };
static HTr tr;

class HMaterial {
public:
	bool effectsBackSides;
	bool receivesBackSides;
	bool LightEffectsBackSides( void ) const { return effectsBackSides; }
	bool ReceivesLightingOnBackSides( void ) const { return receivesBackSides; }
};

struct HRenderLightParms { bool pointLight; idVec3 origin; idMat3 axis; idVec3 lightRadius; idVec3 lightCenter; };
class idRenderLightLocal {
public:
	HRenderLightParms parms;
	idVec3 globalLightOrigin;
	idPlane frustum[6];
	int numShadowFrustums;
	shadowFrustum_t shadowFrustums[6];
	const HMaterial *lightShader;
};
struct HRenderEntityParms { bool noSelfShadow; bool noShadow; };
class idRenderEntityLocal {
public:
	HRenderEntityParms parms;
	float modelMatrix[16];
};

void *R_StaticAlloc( int bytes ) { return calloc( bytes > 0 ? bytes : 1, 1 ); }
void *R_ClearedStaticAlloc( int bytes ) { return calloc( bytes > 0 ? bytes : 1, 1 ); }
void R_StaticFree( void *data ) { free( data ); }
srfTriangles_t *R_AllocStaticTriSurf( void ) { return (srfTriangles_t *)calloc( 1, sizeof( srfTriangles_t ) ); }
void R_ReallyFreeStaticTriSurf( srfTriangles_t *tri ) { free( tri ); }
void R_AllocStaticTriSurfIndexes( srfTriangles_t *tri, int numIndexes ) { tri->indexes = (glIndex_t *)calloc( numIndexes + 1, sizeof( glIndex_t ) ); }
void R_ResizeStaticTriSurfIndexes( srfTriangles_t *tri, int numIndexes ) {}
void R_AllocStaticTriSurfShadowVerts( srfTriangles_t *tri, int numVerts ) { tri->shadowVertexes = (shadowCache_t *)calloc( numVerts + 1, sizeof( shadowCache_t ) ); }
void R_ResizeStaticTriSurfShadowVerts( srfTriangles_t *tri, int numVerts ) {}
void R_AllocStaticTriSurfPlanes( srfTriangles_t *tri, int numIndexes ) { tri->facePlanes = (idPlane *)calloc( numIndexes + 1, sizeof( idPlane ) ); }
void R_ReferenceStaticTriSurfVerts( srfTriangles_t *tri, const srfTriangles_t *reference ) { tri->verts = reference->verts; }
void R_ReferenceStaticTriSurfIndexes( srfTriangles_t *tri, const srfTriangles_t *reference ) { tri->indexes = reference->indexes; }
optimizedShadow_t SuperOptimizeOccluders( idVec4 *verts, glIndex_t *indexes, int numIndexes, idPlane projectionPlane, idVec3 projectionOrigin ) {
	common->FatalError( "SuperOptimizeOccluders is not part of the harness" );
	optimizedShadow_t o; memset( &o, 0, sizeof( o ) ); return o;
}
void CleanupOptimizedShadowTris( srfTriangles_t *tri ) {}

// the allocators of tr_trisurf.cpp
template< class T > struct HAlloc { T *Alloc( int n ) { return (T *)calloc( n > 0 ? n : 1, sizeof( T ) ); } void Free( T *p ) { free( p ); } };
static HAlloc<glIndex_t> triSilIndexAllocator;
static HAlloc<silEdge_t> triSilEdgeAllocator;
static HAlloc<idDrawVert> triVertexAllocator;
static HAlloc<idPlane> triPlaneAllocator;
static HAlloc<int> triMirroredVertAllocator;
static HAlloc<int> triDupVertAllocator;
void R_AllocStaticTriSurfVerts( srfTriangles_t *tri, int numVerts ) { tri->verts = triVertexAllocator.Alloc( numVerts + 1 ); }
// R_BuildDeformInfo asks for the dominant triangles with unsmoothed tangents (deform 2, ninth slice): the real one
static HAlloc<dominantTri_t> triDominantTrisAllocator;
void R_BuildDominantTris( srfTriangles_t *tri );
void R_DeriveTangents( srfTriangles_t *tri, bool allocFacePlanes = true );

#define idMaterial HMaterial

srfTriangles_t *R_CreateVertexProgramTurboShadowVolume( const idRenderEntityLocal *ent, const srfTriangles_t *tri, const idRenderLightLocal *light, srfCullInfo_t &cullInfo );
srfTriangles_t *R_CreateTurboShadowVolume( const idRenderEntityLocal *ent, const srfTriangles_t *tri, const idRenderLightLocal *light, srfCullInfo_t &cullInfo );

// ------------------------------------------------------------------------------------------ the real code

@@TRMAIN@@

@@TRISURF@@

namespace hInteraction {
@@INTERACTION@@
}
using hInteraction::R_CalcInteractionFacing;
using hInteraction::R_CalcInteractionCullBits;
using hInteraction::R_FreeInteractionCullInfo;

namespace hStencil {
@@STENCIL@@
}

@@TURBO@@

#undef idMaterial

// ------------------------------------------------------------------------------------------ the driver

static unsigned int Bits( float f ) { unsigned int u; memcpy( &u, &f, 4 ); return u; }

static void PrintBounds( const idBounds &b ) {
	fprintf( g_out, " %08X %08X %08X %08X %08X %08X", Bits( b[0][0] ), Bits( b[0][1] ), Bits( b[0][2] ), Bits( b[1][0] ), Bits( b[1][1] ), Bits( b[1][2] ) );
}

static void PrintIndexes( const char *tag, const glIndex_t *indexes, int count ) {
	fprintf( g_out, "%s", tag );
	for ( int i = 0; i < count; i++ ) {
		fprintf( g_out, " %d", indexes[i] );
	}
	fprintf( g_out, "\n" );
}

static void PrintBytes( const char *tag, const byte *bytes, int count ) {
	fprintf( g_out, "%s ", tag );
	for ( int i = 0; i < count; i++ ) {
		fprintf( g_out, "%d", bytes[i] );
	}
	fprintf( g_out, "\n" );
}

static void PrintCullInfo( const srfTriangles_t *tri, const srfCullInfo_t &cullInfo ) {
	if ( cullInfo.facing != NULL ) {
		PrintBytes( "FACING", cullInfo.facing, tri->numIndexes / 3 + 1 );
	} else {
		fprintf( g_out, "FACING NONE\n" );
	}
	if ( cullInfo.cullBits == LIGHT_CULL_ALL_FRONT ) {
		fprintf( g_out, "CULLBITS ALL\n" );
	} else if ( cullInfo.cullBits != NULL ) {
		fprintf( g_out, "CULLBITS" );
		for ( int i = 0; i < tri->numVerts; i++ ) {
			fprintf( g_out, " %d", cullInfo.cullBits[i] );
		}
		fprintf( g_out, "\n" );
	} else {
		fprintf( g_out, "CULLBITS NONE\n" );
	}
}

static void PrintLightTris( const char *tag, const srfTriangles_t *lightTris ) {
	if ( lightTris == NULL ) {
		fprintf( g_out, "%s NULL\n", tag );
		return;
	}
	fprintf( g_out, "%s %d BOUNDS", tag, lightTris->numIndexes );
	PrintBounds( lightTris->bounds );
	fprintf( g_out, "\n" );
	PrintIndexes( "IDX", lightTris->indexes, lightTris->numIndexes );
}

static void PrintShadow( const char *tag, const srfTriangles_t *shadow ) {
	if ( shadow == NULL ) {
		fprintf( g_out, "%s NULL\n", tag );
		return;
	}
	fprintf( g_out, "%s %d %d %d %d %d CLEARED %d\n", tag, shadow->numVerts, shadow->numIndexes, shadow->numShadowIndexesNoCaps,
		shadow->numShadowIndexesNoFrontCaps, shadow->shadowCapPlaneBits, shadow->bounds.IsCleared() ? 1 : 0 );
	if ( shadow->shadowVertexes != NULL ) {
		for ( int i = 0; i < shadow->numVerts; i++ ) {
			const idVec4 &v = shadow->shadowVertexes[i].xyz;
			fprintf( g_out, "VERT %08X %08X %08X %08X\n", Bits( v[0] ), Bits( v[1] ), Bits( v[2] ), Bits( v[3] ) );
		}
	}
	PrintIndexes( "IDX", shadow->indexes, shadow->numIndexes );
}

static void ClearCullInfo( srfCullInfo_t &cullInfo ) {
	cullInfo.facing = NULL;
	cullInfo.cullBits = NULL;
}

int main( int argc, char **argv ) {
	if ( argc < 3 ) {
		printf( "usage: harness_shadow <scenario.scn> <golden.txt>\n" );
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

	idRenderLightLocal light;
	memset( &light, 0, sizeof( light ) );
	light.parms.pointLight = true;
	light.parms.axis.Identity();
	idRenderEntityLocal entity;
	memset( &entity, 0, sizeof( entity ) );
	idVec3 entityOrigin( 0, 0, 0 );
	int quarter = 0;
	HMaterial lightShader = { false, false };
	HMaterial shader = { false, false };
	std::vector<idDrawVert> verts;
	std::vector<idVec3> posed;
	std::vector<glIndex_t> indexes;
	bool deform = false;
	bool unsmoothed = false;
	bool reverse = false;

	char line[1024];
	while ( fgets( line, sizeof( line ), in ) != NULL ) {
		float a, b, c, d, e, f, g, h, k;
		int i1, i2, i3;
		if ( line[0] == '#' || line[0] == '\n' || line[0] == '\r' || line[0] == 0 ) {
			continue;
		}
		if ( sscanf( line, "light %f %f %f %f %f %f %f %f %f", &a, &b, &c, &d, &e, &f, &g, &h, &k ) == 9 ) {
			light.parms.origin.Set( a, b, c );
			light.parms.lightRadius.Set( d, e, f );
			light.parms.lightCenter.Set( g, h, k );
		} else if ( sscanf( line, "entity %f %f %f %d", &a, &b, &c, &i1 ) == 4 ) {
			entityOrigin.Set( a, b, c );
			quarter = i1;
		} else if ( sscanf( line, "backfaces %d", &i1 ) == 1 ) {
			shader.receivesBackSides = i1 != 0;
		} else if ( sscanf( line, "reverse %d", &i1 ) == 1 ) {
			reverse = i1 != 0;
		} else if ( sscanf( line, "deform %d", &i1 ) == 1 ) {
			deform = i1 != 0;
			unsmoothed = i1 == 2;
		} else if ( sscanf( line, "p %f %f %f", &a, &b, &c ) == 3 ) {
			posed.push_back( idVec3( a, b, c ) );
		} else if ( sscanf( line, "v %f %f %f %f %f", &a, &b, &c, &d, &e ) == 5 ) {
			idDrawVert v;
			v.Clear();
			v.xyz.Set( a, b, c );
			v.st.Set( d, e );
			verts.push_back( v );
		} else if ( sscanf( line, "t %d %d %d", &i1, &i2, &i3 ) == 3 ) {
			indexes.push_back( i1 );
			indexes.push_back( i2 );
			indexes.push_back( i3 );
		} else {
			printf( "bad line: %s", line );
			return 2;
		}
	}
	fclose( in );

	// the light as R_DeriveLightData makes it (fifth slice): the projection of a point light (the lines of R_DeriveLightData),
	// the real R_SetLightFrustum, the planes turned by the real R_LocalPlaneToGlobal
	light.globalLightOrigin = light.parms.origin + light.parms.axis * light.parms.lightCenter;
	{
		idPlane lightProject[4];
		float lightMatrix[16];
		memset( lightProject, 0, sizeof( lightProject ) );
		lightProject[0][0] = 0.5f / light.parms.lightRadius[0];
		lightProject[1][1] = 0.5f / light.parms.lightRadius[1];
		lightProject[3][2] = 0.5f / light.parms.lightRadius[2];
		lightProject[0][3] = 0.5f;
		lightProject[1][3] = 0.5f;
		lightProject[2][3] = 1.0f;
		lightProject[3][3] = 0.5f;
		R_SetLightFrustum( lightProject, light.frustum );
		R_AxisToModelMatrix( light.parms.axis, light.parms.origin, lightMatrix );
		for ( int i = 0; i < 6; i++ ) {
			idPlane temp = light.frustum[i];
			R_LocalPlaneToGlobal( lightMatrix, temp, light.frustum[i] );
		}
	}
	light.lightShader = &lightShader;
	hStencil::R_MakeShadowFrustums( &light );
	for ( int i = 0; i < light.numShadowFrustums; i++ ) {
		const shadowFrustum_t &frust = light.shadowFrustums[i];
		fprintf( g_out, "FRUSTUM %d %d %d", i, frust.numPlanes, frust.makeClippedPlanes ? 1 : 0 );
		for ( int j = 0; j < 6; j++ ) {
			fprintf( g_out, " %08X %08X %08X %08X", Bits( frust.planes[j][0] ), Bits( frust.planes[j][1] ), Bits( frust.planes[j][2] ),
				Bits( frust.planes[j][3] ) );
		}
		fprintf( g_out, "\n" );
	}

	// the entity: quarter turns about z
	idMat3 axis;
	axis.Identity();
	for ( int i = 0; i < quarter; i++ ) {
		idMat3 turn( 0, 1, 0, -1, 0, 0, 0, 0, 1 );
		axis = axis * turn;
	}
	R_AxisToModelMatrix( axis, entityOrigin, entity.modelMatrix );

	silEdges = (silEdge_t *)calloc( MAX_SIL_EDGES, sizeof( silEdge_t ) );
	srfTriangles_t *tri = R_AllocStaticTriSurf();
	if ( deform ) {
		// idMD5Mesh::ParseMesh: the deform info on the reference pose
		if ( posed.size() != verts.size() ) {
			printf( "deform: %d positions for %d vertexes\n", (int)posed.size(), (int)verts.size() );
			return 2;
		}
		deformInfo_t *deformInfo = R_BuildDeformInfo( (int)verts.size(), &verts[0], (int)indexes.size(), &indexes[0], unsmoothed );
		fprintf( g_out, "DEFORM %d %d %d %d %d %d\n", deformInfo->numSourceVerts, deformInfo->numOutputVerts, deformInfo->numIndexes,
			deformInfo->numSilEdges, deformInfo->numMirroredVerts, deformInfo->numDupVerts );
		PrintIndexes( "MIRROR", deformInfo->mirroredVerts, deformInfo->numMirroredVerts );
		PrintIndexes( "DUP", deformInfo->dupVerts, deformInfo->numDupVerts * 2 );
		// idMD5Mesh::UpdateSurface with the positions of the pose (TransformVerts is given by the scenario)
		tri->deformedSurface = true;
		tri->numIndexes = deformInfo->numIndexes;
		tri->indexes = deformInfo->indexes;
		tri->silIndexes = deformInfo->silIndexes;
		tri->numMirroredVerts = deformInfo->numMirroredVerts;
		tri->mirroredVerts = deformInfo->mirroredVerts;
		tri->numDupVerts = deformInfo->numDupVerts;
		tri->dupVerts = deformInfo->dupVerts;
		tri->numSilEdges = deformInfo->numSilEdges;
		tri->silEdges = deformInfo->silEdges;
		tri->dominantTris = deformInfo->dominantTris;
		tri->numVerts = deformInfo->numOutputVerts;
		R_AllocStaticTriSurfVerts( tri, tri->numVerts );
		for ( int i = 0; i < deformInfo->numSourceVerts; i++ ) {
			tri->verts[i].Clear();
			tri->verts[i].st = verts[i].st;
			tri->verts[i].xyz = posed[i];
		}
		int base = deformInfo->numOutputVerts - deformInfo->numMirroredVerts;
		for ( int i = 0; i < deformInfo->numMirroredVerts; i++ ) {
			tri->verts[base + i] = tri->verts[deformInfo->mirroredVerts[i]];
		}
		R_BoundTriSurf( tri );
	} else {
		// the surface, cleaned as R_CleanupTriangles does it for the silhouettes (after R_ReverseTriangles for a back side)
		tri->numVerts = (int)verts.size();
		tri->verts = (idDrawVert *)calloc( tri->numVerts + 1, sizeof( idDrawVert ) );
		for ( int i = 0; i < tri->numVerts; i++ ) {
			tri->verts[i] = verts[i];
		}
		tri->numIndexes = (int)indexes.size();
		tri->indexes = (glIndex_t *)calloc( tri->numIndexes + 1, sizeof( glIndex_t ) );
		for ( int i = 0; i < tri->numIndexes; i++ ) {
			tri->indexes[i] = indexes[i];
		}
		if ( reverse ) {
			R_ReverseTriangles( tri );
		}
		R_CreateSilIndexes( tri );
		R_RemoveDegenerateTriangles( tri );
		R_IdentifySilEdges( tri, true );
		R_BoundTriSurf( tri );
	}
	fprintf( g_out, "CLEAN %d %d %d %d\n", tri->numVerts, tri->numIndexes, tri->numSilEdges, tri->perfectHull ? 1 : 0 );
	PrintIndexes( "IDX", tri->indexes, tri->numIndexes );
	PrintIndexes( "SIL", tri->silIndexes, tri->numIndexes );
	for ( int i = 0; i < tri->numSilEdges; i++ ) {
		fprintf( g_out, "EDGE %d %d %d %d\n", tri->silEdges[i].p1, tri->silEdges[i].p2, tri->silEdges[i].v1, tri->silEdges[i].v2 );
	}
	fprintf( g_out, "BOUNDS" );
	PrintBounds( tri->bounds );
	fprintf( g_out, "\n" );

	srfCullInfo_t cullInfo;

	ClearCullInfo( cullInfo );
	R_CalcInteractionFacing( &entity, tri, &light, cullInfo );
	R_CalcInteractionCullBits( &entity, tri, &light, cullInfo );
	PrintCullInfo( tri, cullInfo );

	ClearCullInfo( cullInfo );
	PrintLightTris( "LIGHT", hInteraction::R_CreateLightTris( &entity, tri, &light, &shader, cullInfo ) );

	ClearCullInfo( cullInfo );
	PrintShadow( "VPTURBO", R_CreateVertexProgramTurboShadowVolume( &entity, tri, &light, cullInfo ) );

	ClearCullInfo( cullInfo );
	PrintShadow( "CPUTURBO", R_CreateTurboShadowVolume( &entity, tri, &light, cullInfo ) );

	ClearCullInfo( cullInfo );
	PrintShadow( "STATIC", hStencil::R_CreateShadowVolume( &entity, tri, &light, SG_STATIC, cullInfo ) );

	// a deferred light surface: the shadow first (it may change the facing), then the light triangles on the same cull info
	ClearCullInfo( cullInfo );
	PrintShadow( "DEFERRED", R_CreateVertexProgramTurboShadowVolume( &entity, tri, &light, cullInfo ) );
	PrintCullInfo( tri, cullInfo );
	PrintLightTris( "LIGHTAFTER", hInteraction::R_CreateLightTris( &entity, tri, &light, &shader, cullInfo ) );

	if ( deform ) {
		// ninth slice: the tangents the backend asks for (R_CreateAmbientCache, r_useDeferredTangents 1)
		R_DeriveTangents( tri );
		fprintf( g_out, "TANGENTS %d %d\n", tri->numVerts, tri->dominantTris != NULL ? 1 : 0 );
		for ( int i = 0; i < tri->numVerts; i++ ) {
			const idDrawVert &v = tri->verts[i];
			fprintf( g_out, "TANGENT %d %08X %08X %08X %08X %08X %08X %08X %08X %08X\n", i, Bits( v.normal.x ), Bits( v.normal.y ), Bits( v.normal.z ),
				Bits( v.tangents[0].x ), Bits( v.tangents[0].y ), Bits( v.tangents[0].z ), Bits( v.tangents[1].x ), Bits( v.tangents[1].y ),
				Bits( v.tangents[1].z ) );
		}
	}

	fclose( g_out );
	return 0;
}
