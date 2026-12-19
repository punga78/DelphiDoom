// Issue #255 (Doom 3, the combat model of the actors): driver of the parity harness of the trace against the triangles of a render
// model. Written for this repository (GPL v2 or later). It is linked with the REAL idlib (built as in Tools\Verifica\108, with the
// generic SIMD processor) and with the REAL code that Build-Harness-Trace.ps1 cuts out of Reference\doom3\neo at build time and puts
// where the BODIES marker is (nothing of Doom 3 is stored in the repository):
//   renderer\tr_trisurf.cpp   R_DeriveFacePlanes (SIMDProcessor->DeriveTriPlanes)
//   renderer\tr_trace.cpp     R_LocalTrace (SIMDProcessor->TracePointCull)
//   renderer\Model_md5.cpp    idMD5Mesh::NearestJoint
// srfTriangles_t and idMD5Mesh are fakes with the members the real code uses.
//
// Usage: harness_trace.exe <scenario.scn> <golden.txt>
//
// SCENARIO (one command per line, '#' and empty lines skipped, every command echoed as "CMD <line>"); numbers are decimal:
//   surface                                       a new surface, no vertexes
//   vert x y z                                    a vertex of the surface
//   tri a b c                                     a triangle of the surface
//   trace sx sy sz ex ey ez radius                R_LocalTrace on the surface (the planes are derived at the first trace)
//   mesh <numVerts>                               a new mesh with that many vertexes (texCoords), no weights
//   weight <joint> <w> <last 0|1>                 the next weight: joint, weight, last weight of its vertex
//   nearest a b c                                 idMD5Mesh::NearestJoint
// GOLDEN (floats as their bits, %08X):
//   TRACE fraction point(3) normal(3) i0 i1 i2   (point, normal and indexes only for a fraction below 1)
//   NEAREST joint
#include "../idlib/precompiled.h"
#pragma hdrstop
#include "../idlib/math/Simd_Generic.h"

static FILE *g_golden;

// the collision stub of 108 has a srfTriangles_t of its own: the one of the harness gets another name
#define srfTriangles_t hSrfTriangles_t
#define localTrace_t hLocalTrace_t
#define glIndex_t hGlIndex_t
typedef int glIndex_t;
struct srfTrianglesHarness {
	int numVerts;
	idDrawVert *verts;
	int numIndexes;
	glIndex_t *indexes;
	idPlane *facePlanes;
	bool facePlanesCalculated;
};
typedef struct srfTrianglesHarness srfTriangles_t;
typedef struct {
	float fraction;
	idVec3 point;
	idVec3 normal;
	int indexes[3];
} localTrace_t;

void R_AllocStaticTriSurfPlanes( srfTriangles_t *tri, int numIndexes ) { tri->facePlanes = (idPlane *)calloc( numIndexes + 1, sizeof( idPlane ) ); }

class idMD5Mesh {
public:
	idList<idVec2> texCoords;
	idVec4 *scaledWeights;
	int *weightIndex;
	int NearestJoint( int a, int b, int c ) const;
};

// the REAL bodies
@@BODIES@@

// ------------------------------------------------------------------------------------------ the driver

static void F( float f ) { unsigned int u; memcpy( &u, &f, 4 ); fprintf( g_golden, " %08X", u ); }
static void V( const idVec3 &v ) { F( v.x ); F( v.y ); F( v.z ); }

static char tok[ 64 ][ 128 ];
static int ntok = 0;
static float Wf( size_t i ) { return (float) atof( tok[i] ); }
static int Wi( size_t i ) { return atoi( tok[i] ); }
static idVec3 Wv( size_t i ) { return idVec3( Wf( i ), Wf( i + 1 ), Wf( i + 2 ) ); }

static idList<idDrawVert> verts;
static idList<glIndex_t> indexes;
static srfTriangles_t tri;
static idMD5Mesh mesh;
static idList<idVec4> weights;
static idList<int> weightIndexes;

static void Run( const idStr &cmd ) {
	if ( cmd == "surface" ) {
		verts.Clear(); indexes.Clear();
		if ( tri.facePlanes ) { free( tri.facePlanes ); }
		memset( &tri, 0, sizeof( tri ) );
		return;
	}
	if ( cmd == "vert" ) { idDrawVert v; v.Clear(); v.xyz = Wv( 1 ); verts.Append( v ); return; }
	if ( cmd == "tri" ) { indexes.Append( Wi( 1 ) ); indexes.Append( Wi( 2 ) ); indexes.Append( Wi( 3 ) ); return; }
	if ( cmd == "trace" ) {
		tri.numVerts = verts.Num(); tri.verts = verts.Ptr(); tri.numIndexes = indexes.Num(); tri.indexes = indexes.Ptr();
		localTrace_t hit = R_LocalTrace( Wv( 1 ), Wv( 4 ), Wf( 7 ), &tri );
		fprintf( g_golden, "TRACE" ); F( hit.fraction );
		if ( hit.fraction < 1.0f ) {
			V( hit.point ); V( hit.normal );
			fprintf( g_golden, " %d %d %d", hit.indexes[0], hit.indexes[1], hit.indexes[2] );
		}
		fprintf( g_golden, "\n" );
		return;
	}
	if ( cmd == "mesh" ) {
		mesh.texCoords.SetNum( Wi( 1 ) );
		weights.Clear(); weightIndexes.Clear();
		return;
	}
	if ( cmd == "weight" ) {
		weights.Append( idVec4( 0, 0, 0, Wf( 2 ) ) );
		weightIndexes.Append( Wi( 1 ) * sizeof( idJointMat ) );
		weightIndexes.Append( Wi( 3 ) );
		return;
	}
	if ( cmd == "nearest" ) {
		mesh.scaledWeights = weights.Ptr();
		mesh.weightIndex = weightIndexes.Ptr();
		fprintf( g_golden, "NEAREST %d\n", mesh.NearestJoint( Wi( 1 ), Wi( 2 ), Wi( 3 ) ) );
		return;
	}
	fprintf( g_golden, "UNKNOWN %s\n", cmd.c_str() );
}

int main( int argc, char **argv ) {
	if ( argc < 3 ) { fprintf( stderr, "usage: harness_trace <scenario> <golden>\n" ); return 1; }
	static idSIMD_Generic generic;
	SIMDProcessor = &generic;
	Swap_Init();
	idMath::Init();
	idStr::InitMemory();
	memset( &tri, 0, sizeof( tri ) );
	g_golden = fopen( argv[2], "wb" );
	if ( !g_golden ) return 1;
	FILE *scn = fopen( argv[1], "rb" );
	if ( !scn ) return 1;
	char line[2048];
	while ( fgets( line, sizeof( line ), scn ) ) {
		int n = (int) strlen( line );
		while ( n > 0 && ( line[n - 1] == 10 || line[n - 1] == 13 ) ) line[--n] = 0;
		if ( n == 0 || line[0] == 35 ) continue;
		fprintf( g_golden, "CMD %s\n", line );
		ntok = 0;
		for ( char *t = strtok( line, " " ); t && ntok < 64; t = strtok( NULL, " " ) ) { strcpy( tok[ ntok++ ], t ); }
		Run( idStr( tok[0] ) );
	}
	fclose( scn );
	fclose( g_golden );
	return 0;
}
