// Issue #255 (Doom 3, phase 8, ARB2 backend, the scene adapter): driver of the independent check of what the adapter takes from
// the frontend. Written for this repository (GPL v2 or later). It is linked with the REAL idlib (built as in Tools\Verifica\108)
// and with the REAL renderer code that Build-Harness-BackendScene.ps1 cuts out of Reference\doom3\neo at build time and puts
// where the @@...@@ markers are (nothing of Doom 3 is stored in the repository):
//   Model.h        silEdge_t, lightingCache_t, shadowCache_t, srfTriangles_t
//   tr_main.cpp    R_AxisToModelMatrix, myGlMultMatrix, R_SetViewMatrix
//   tr_trisurf.cpp R_CleanupTriangles and every function it calls (R_RangeCheckIndexes, R_CreateSilRemap, R_CreateSilIndexes,
//                  R_RemoveDegenerateTriangles, R_TestDegenerateTextureSpace, R_DefineEdge, SilEdgeSort, R_IdentifySilEdges,
//                  R_FaceNegativePolarity, R_DuplicateMirroredVertexes, R_CreateDupVerts, R_BoundTriSurf, R_BuildDominantTris,
//                  R_DeriveUnsmoothedTangents, R_DeriveFacePlanes, R_DeriveFaceTangents, R_DeriveTangentsWithoutNormals,
//                  R_DeriveTangents), R_CopyStaticTriSurf and R_ReverseTriangles
// The .proc is read with the REAL idLexer as idRenderWorldLocal::ParseModel reads it (the vertexes with Parse1DMatrix, the
// indexes with ParseInt), every _areaN model is finished as idRenderModelStatic::FinishSurfaces does (the back sides of the
// materials that ShouldCreateBackSides appended after the originals, R_CleanupTriangles with generateNormals false and the
// unsmoothed tangents of the material). The two flags of every material come from the Delphi side (materials.txt: the
// declarations are not compiled here); the vertex memory is cleared (the colour of a .proc vertex is not set by the original).
//
// Usage: harness_backendscene.exe <folder>
//   <folder>\mars_city1.proc   the .proc of the map (written by the Delphi test from the pak)
//   <folder>\materials.txt     material <name> <backSides 0|1> <unsmoothedTangents 0|1>
//   <folder>\spaces.in.txt     view <ox> <oy> <oz> <axis 9>, then entity <handle> <ox> <oy> <oz> <axis 9> (floats as #bits)
// writes
//   <folder>\proc_vertexes.cpp.txt   surf <model> <index> <material> <numVerts> <numIndexes>, idx ..., v <14 floats>
//   <folder>\spaces.cpp.txt          view <worldSpace.modelViewMatrix>, space <handle> <modelMatrix> <modelViewMatrix>
#include "../idlib/precompiled.h"
#pragma hdrstop
#include "../idlib/math/Simd_Generic.h"
#include <vector>

// the collision harness of 108 has a reduced srfTriangles_t of its own: the real one gets another name here
#define srfTriangles_s hSrfTriangles_s
#define srfTriangles_t hSrfTriangles_t

// ------------------------------------------------------------------------------------------ the renderer types (real)

typedef int glIndex_t;
typedef struct dominantTri_s dominantTri_t;
struct vertCache_s;

@@MODEL_TYPES@@

// ------------------------------------------------------------------------------------------ fakes of the engine

struct HCvar { int v; bool GetBool( void ) const { return v != 0; } };
static HCvar r_useSilRemap = { 1 };

struct HPerformanceCounters { int c_createLightTris; int c_createShadowVolumes; int c_tangentIndexes; };
struct HTr { HPerformanceCounters pc; };
static HTr tr;

// the members of viewDef_t and viewEntity_t that R_SetViewMatrix writes
struct viewEntity_t { float modelMatrix[16]; float modelViewMatrix[16]; };
struct HRenderView { idVec3 vieworg; idMat3 viewaxis; };
struct viewDef_t { HRenderView renderView; viewEntity_t worldSpace; };

void *R_StaticAlloc( int bytes ) { return calloc( bytes > 0 ? bytes : 1, 1 ); }
void *R_ClearedStaticAlloc( int bytes ) { return calloc( bytes > 0 ? bytes : 1, 1 ); }
void R_StaticFree( void *data ) { free( data ); }
srfTriangles_t *R_AllocStaticTriSurf( void ) { return (srfTriangles_t *)calloc( 1, sizeof( srfTriangles_t ) ); }
void R_AllocStaticTriSurfIndexes( srfTriangles_t *tri, int numIndexes ) { tri->indexes = (glIndex_t *)calloc( numIndexes + 1, sizeof( glIndex_t ) ); }
void R_ResizeStaticTriSurfIndexes( srfTriangles_t *tri, int numIndexes ) {}
void R_AllocStaticTriSurfPlanes( srfTriangles_t *tri, int numIndexes ) { tri->facePlanes = (idPlane *)calloc( numIndexes + 1, sizeof( idPlane ) ); }

// the allocators of tr_trisurf.cpp (cleared memory)
template< class T > struct HAlloc { T *Alloc( int n ) { return (T *)calloc( n > 0 ? n : 1, sizeof( T ) ); } void Free( T *p ) { free( p ); } };
static HAlloc<glIndex_t> triSilIndexAllocator;
static HAlloc<silEdge_t> triSilEdgeAllocator;
static HAlloc<idDrawVert> triVertexAllocator;
static HAlloc<idPlane> triPlaneAllocator;
static HAlloc<int> triMirroredVertAllocator;
static HAlloc<int> triDupVertAllocator;
static HAlloc<dominantTri_t> triDominantTrisAllocator;
// R_DuplicateMirroredVertexes grows the vertexes: a vertex array of its own size plus the mirrored ones
void R_AllocStaticTriSurfVerts( srfTriangles_t *tri, int numVerts ) { tri->verts = triVertexAllocator.Alloc( numVerts + 1 ); }
void R_ResizeStaticTriSurfVerts( srfTriangles_t *tri, int numVerts ) {
	idDrawVert *verts = triVertexAllocator.Alloc( numVerts + 1 );
	memcpy( verts, tri->verts, tri->numVerts * sizeof( idDrawVert ) );
	tri->verts = verts;
}
void R_BuildDominantTris( srfTriangles_t *tri );
void R_DeriveTangents( srfTriangles_t *tri, bool allocFacePlanes = true );

// ------------------------------------------------------------------------------------------ the real code

@@TRMAIN@@

@@TRISURF@@

// ------------------------------------------------------------------------------------------ the driver

static unsigned int Bits( float f ) { unsigned int u; memcpy( &u, &f, 4 ); return u; }

static float FromBits( const char *text ) {
	unsigned int u = (unsigned int)strtoul( text + 1, NULL, 16 );
	float f;
	memcpy( &f, &u, 4 );
	return f;
}

// the idlib forbids the string functions of the C library and <string>: names in idStr, a linear list of the materials
struct HMaterialFlags { idStr name; bool backSides; bool unsmoothed; };
static std::vector<HMaterialFlags> g_materials;

static HMaterialFlags Flags( const char *name ) {
	for ( size_t i = 0; i < g_materials.size(); i++ ) {
		if ( g_materials[i].name == name ) {
			return g_materials[i];
		}
	}
	HMaterialFlags none = { name, false, false };
	return none;
}

static char *ReadAll( const char *path, int &length ) {
	FILE *f = fopen( path, "rb" );
	if ( f == NULL ) {
		return NULL;
	}
	fseek( f, 0, SEEK_END );
	length = (int)ftell( f );
	fseek( f, 0, SEEK_SET );
	char *text = (char *)malloc( length + 1 );
	fread( text, 1, length, f );
	text[length] = 0;
	fclose( f );
	return text;
}

static void DumpSurface( FILE *out, const char *model, int index, const char *material, const srfTriangles_t *tri ) {
	fprintf( out, "surf %s %d %s %d %d\n", model, index, material, tri->numVerts, tri->numIndexes );
	fprintf( out, "idx" );
	for ( int i = 0; i < tri->numIndexes; i++ ) {
		fprintf( out, " %d", tri->indexes[i] );
	}
	fprintf( out, "\n" );
	for ( int i = 0; i < tri->numVerts; i++ ) {
		const idDrawVert &v = tri->verts[i];
		fprintf( out, "v %08X %08X %08X %08X %08X %08X %08X %08X %08X %08X %08X %08X %08X %08X %02X%02X%02X%02X\n",
			Bits( v.xyz[0] ), Bits( v.xyz[1] ), Bits( v.xyz[2] ), Bits( v.st[0] ), Bits( v.st[1] ),
			Bits( v.normal[0] ), Bits( v.normal[1] ), Bits( v.normal[2] ),
			Bits( v.tangents[0][0] ), Bits( v.tangents[0][1] ), Bits( v.tangents[0][2] ),
			Bits( v.tangents[1][0] ), Bits( v.tangents[1][1] ), Bits( v.tangents[1][2] ),
			v.color[0], v.color[1], v.color[2], v.color[3] );
	}
}

// idRenderWorldLocal::ParseModel, then FinishSurfaces (back sides and R_CleanupTriangles) for one model
static void ParseModel( idLexer *src, FILE *out ) {
	idToken token;
	src->ExpectTokenString( "{" );
	src->ExpectAnyToken( &token );
	idStr name = token;
	int numSurfaces = src->ParseInt();
	std::vector<srfTriangles_t *> tris;
	std::vector<idStr> shaders;
	for ( int i = 0; i < numSurfaces; i++ ) {
		src->ExpectTokenString( "{" );
		src->ExpectAnyToken( &token );
		shaders.push_back( token );
		srfTriangles_t *tri = R_AllocStaticTriSurf();
		tri->numVerts = src->ParseInt();
		tri->numIndexes = src->ParseInt();
		R_AllocStaticTriSurfVerts( tri, tri->numVerts );
		for ( int j = 0; j < tri->numVerts; j++ ) {
			float vec[8];
			src->Parse1DMatrix( 8, vec );
			tri->verts[j].xyz[0] = vec[0];
			tri->verts[j].xyz[1] = vec[1];
			tri->verts[j].xyz[2] = vec[2];
			tri->verts[j].st[0] = vec[3];
			tri->verts[j].st[1] = vec[4];
			tri->verts[j].normal[0] = vec[5];
			tri->verts[j].normal[1] = vec[6];
			tri->verts[j].normal[2] = vec[7];
		}
		R_AllocStaticTriSurfIndexes( tri, tri->numIndexes );
		for ( int j = 0; j < tri->numIndexes; j++ ) {
			tri->indexes[j] = src->ParseInt();
		}
		src->ExpectTokenString( "}" );
		tris.push_back( tri );
	}
	src->ExpectTokenString( "}" );
	if ( name.Cmpn( "_area", 5 ) != 0 ) {
		return;
	}
	// FinishSurfaces: the back sides after the originals
	int numOriginal = (int)tris.size();
	for ( int i = 0; i < numOriginal; i++ ) {
		if ( Flags( shaders[i].c_str() ).backSides ) {
			srfTriangles_t *newTri = R_CopyStaticTriSurf( tris[i] );
			R_ReverseTriangles( newTri );
			tris.push_back( newTri );
			shaders.push_back( shaders[i] );
		}
	}
	for ( int i = 0; i < (int)tris.size(); i++ ) {
		R_CleanupTriangles( tris[i], tris[i]->generateNormals, true, Flags( shaders[i].c_str() ).unsmoothed );
		DumpSurface( out, name.c_str(), i, shaders[i].c_str(), tris[i] );
		fflush( out );
	}
}

static void PrintMatrix( FILE *out, const float *m ) {
	for ( int i = 0; i < 16; i++ ) {
		fprintf( out, " %08X", Bits( m[i] ) );
	}
}

int main( int argc, char **argv ) {
	if ( argc < 2 ) {
		printf( "usage: harness_backendscene <folder>\n" );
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
	// R_InitTriSurfData: the work space of R_IdentifySilEdges
	silEdges = (silEdge_t *)calloc( MAX_SIL_EDGES, sizeof( silEdge_t ) );

	idStr folder = argv[1];
	FILE *mf = fopen( ( folder + "\\materials.txt" ).c_str(), "rt" );
	if ( mf == NULL ) {
		printf( "cannot open materials.txt\n" );
		return 2;
	}
	char line[4096];
	while ( fgets( line, sizeof( line ), mf ) != NULL ) {
		char name[1024];
		int backSides, unsmoothed;
		if ( sscanf( line, "material %1023s %d %d", name, &backSides, &unsmoothed ) == 3 ) {
			HMaterialFlags flags = { name, backSides != 0, unsmoothed != 0 };
			g_materials.push_back( flags );
		}
	}
	fclose( mf );

	int length = 0;
	idStr procPath = folder + "\\mars_city1.proc";
	char *text = ReadAll( procPath.c_str(), length );
	if ( text == NULL ) {
		printf( "cannot open %s\n", procPath.c_str() );
		return 2;
	}
	FILE *out = fopen( ( folder + "\\proc_vertexes.cpp.txt" ).c_str(), "wt" );
	idLexer *src = new idLexer( LEXFL_NOSTRINGCONCAT | LEXFL_NODOLLARPRECOMPILE );
	src->LoadMemory( text, length, procPath.c_str() );
	idToken token;
	src->ReadToken( &token );
	while ( src->ReadToken( &token ) ) {
		if ( token == "model" ) {
			ParseModel( src, out );
		} else {
			src->SkipBracedSection( true );
		}
	}
	fclose( out );

	// R_SetViewMatrix of every view, R_AxisToModelMatrix and myGlMultMatrix of every entity of it
	FILE *sf = fopen( ( folder + "\\spaces.in.txt" ).c_str(), "rt" );
	if ( sf == NULL ) {
		printf( "cannot open spaces.in.txt\n" );
		return 2;
	}
	out = fopen( ( folder + "\\spaces.cpp.txt" ).c_str(), "wt" );
	viewDef_t view;
	memset( &view, 0, sizeof( view ) );
	while ( fgets( line, sizeof( line ), sf ) != NULL ) {
		char f[12][16];
		int handle;
		if ( sscanf( line, "view %15s %15s %15s %15s %15s %15s %15s %15s %15s %15s %15s %15s", f[0], f[1], f[2], f[3], f[4], f[5],
			f[6], f[7], f[8], f[9], f[10], f[11] ) == 12 ) {
			view.renderView.vieworg.Set( FromBits( f[0] ), FromBits( f[1] ), FromBits( f[2] ) );
			for ( int i = 0; i < 9; i++ ) {
				view.renderView.viewaxis[i / 3][i % 3] = FromBits( f[3 + i] );
			}
			R_SetViewMatrix( &view );
			fprintf( out, "view" );
			PrintMatrix( out, view.worldSpace.modelViewMatrix );
			fprintf( out, "\n" );
		} else if ( sscanf( line, "entity %d %15s %15s %15s %15s %15s %15s %15s %15s %15s %15s %15s %15s", &handle, f[0], f[1], f[2],
			f[3], f[4], f[5], f[6], f[7], f[8], f[9], f[10], f[11] ) == 13 ) {
			idVec3 origin( FromBits( f[0] ), FromBits( f[1] ), FromBits( f[2] ) );
			idMat3 axis;
			for ( int i = 0; i < 9; i++ ) {
				axis[i / 3][i % 3] = FromBits( f[3 + i] );
			}
			float modelMatrix[16], modelViewMatrix[16];
			R_AxisToModelMatrix( axis, origin, modelMatrix );
			myGlMultMatrix( modelMatrix, view.worldSpace.modelViewMatrix, modelViewMatrix );
			fprintf( out, "space %d", handle );
			PrintMatrix( out, modelMatrix );
			PrintMatrix( out, modelViewMatrix );
			fprintf( out, "\n" );
		}
	}
	fclose( sf );
	fclose( out );
	// the idStr of the list of the materials would be freed after the memory of idStr: leave without the destructors
	fflush( NULL );
	_exit( 0 );
	return 0;
}
