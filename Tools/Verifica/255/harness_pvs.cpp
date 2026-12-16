// Issue #255 (Doom 3, phase 8): driver of the sixth parity harness (idPVS). Written for this repository. It is linked with the REAL idlib
// (idWinding, idPlane, idBounds, idVec3, built as in Tools\Verifica\108), the REAL Pvs.h and the REAL Pvs.cpp (the text marked PVS_REAL: the
// whole file but the debug drawing, cut out of the source by Build-Harness-PVS.ps1 at build time; nothing of Doom 3 is stored in the
// repository). The render world is a fake that answers from a dump of the portals of the areas.
//
// Usage: harness_pvs.exe <dump.txt> <result.txt>
//
// DUMP (written by the tests of D3Game from a D3Render world; floats are written as their bits, %08X):
//   areas <N>
//   a <area> <count>                 the portals of the area follow, in the order of GetPortal( area, j )
//   p <areaLeadTo> <points> x y z ...   the winding of the portal seen from the area (counter clockwise), the area it leads to
// RESULT (what idPVS::Init printed, minus the line with the milliseconds, then the set of every area as PVS_ALL_PORTALS_OPEN gives it):
//   PRINT <line>
//   PVS <area> <N characters 0 or 1>
#include "../idlib/precompiled.h"
#pragma hdrstop
#include <vector>

static FILE *g_out;

#define PS_BLOCK_VIEW 1
#define PS_BLOCK_NONE 0

typedef struct exitPortal_s {
	int					areas[2];
	const idWinding *	w;
	int					blockingBits;
	int					portalHandle;
} exitPortal_t;

struct HarnessPortal {
	int areaLeadTo;
	idWinding *w;
};
static std::vector< std::vector<HarnessPortal> > g_areas;

class idRenderWorldHarness {
public:
	int NumAreas( void ) const { return (int) g_areas.size(); }
	int NumPortalsInArea( int areaNum ) { return (int) g_areas[areaNum].size(); }
	exitPortal_t GetPortal( int areaNum, int portalNum ) {
		exitPortal_t p;
		p.areas[0] = areaNum;
		p.areas[1] = g_areas[areaNum][portalNum].areaLeadTo;
		p.w = g_areas[areaNum][portalNum].w;
		p.blockingBits = PS_BLOCK_NONE;
		p.portalHandle = 0;
		return p;
	}
	int PointInArea( const idVec3 & ) const { return -1; }
	int BoundsInAreas( const idBounds &, int *, int ) const { return 0; }
};
static idRenderWorldHarness gameRenderWorldImpl;
static idRenderWorldHarness *gameRenderWorld = &gameRenderWorldImpl;

class idGameLocalHarness {
public:
	void Printf( const char *fmt, ... );
	void Warning( const char *fmt, ... );
	void Error( const char *fmt, ... );
};
static idGameLocalHarness gameLocal;

static const char *trimNl( char *s ) { int n = (int) strlen( s ); while ( n > 0 && s[n - 1] == 10 ) s[--n] = 0; return s; }
void idGameLocalHarness::Printf( const char *fmt, ... ) {
	char b[1024]; va_list a; va_start( a, fmt ); vsprintf( b, fmt, a ); va_end( a );
	// the time it took changes at every run
	if ( strstr( b, "msec to calculate PVS" ) ) { return; }
	fprintf( g_out, "PRINT %s\n", trimNl( b ) );
}
void idGameLocalHarness::Warning( const char *fmt, ... ) { char b[1024]; va_list a; va_start( a, fmt ); vsprintf( b, fmt, a ); va_end( a ); fprintf( g_out, "WARNING %s\n", trimNl( b ) ); }
void idGameLocalHarness::Error( const char *fmt, ... ) { char b[1024]; va_list a; va_start( a, fmt ); vsprintf( b, fmt, a ); va_end( a ); fprintf( g_out, "ERROR %s\n", trimNl( b ) ); fclose( g_out ); exit( 4 ); }

// the REAL Pvs.h
@@PVS_H@@

// the REAL Pvs.cpp (without the debug drawing)
@@PVS_REAL@@

static float bitsToFloat( unsigned int u ) { float f; memcpy( &f, &u, 4 ); return f; }

extern idSys *sys;
extern idCommon *common;
extern idFileSystem *fileSystem;
extern idSIMDProcessor *SIMDProcessor;
#include "../idlib/math/Simd_Generic.h"

int main( int argc, char **argv ) {
	static idSIMD_Generic generic;
	SIMDProcessor = &generic;
	idMath::Init();
	idStr::InitMemory();
	idLib::sys = sys;
	idLib::common = common;
	idLib::fileSystem = fileSystem;
	if ( argc < 3 ) { return 2; }
	FILE *in = fopen( argv[1], "r" );
	if ( !in ) { return 2; }
	g_out = fopen( argv[2], "wb" );
	if ( !g_out ) { return 2; }
	char tag[16];
	int numAreas = 0;
	if ( fscanf( in, "%s %d", tag, &numAreas ) != 2 ) { return 3; }
	g_areas.resize( numAreas );
	for ( int i = 0; i < numAreas; i++ ) {
		int area, count;
		if ( fscanf( in, "%s %d %d", tag, &area, &count ) != 3 ) { return 3; }
		for ( int j = 0; j < count; j++ ) {
			HarnessPortal hp;
			int pts;
			if ( fscanf( in, "%s %d %d", tag, &hp.areaLeadTo, &pts ) != 3 ) { return 3; }
			hp.w = new idWinding( pts );
			for ( int k = 0; k < pts; k++ ) {
				unsigned int x, y, z;
				if ( fscanf( in, "%x %x %x", &x, &y, &z ) != 3 ) { return 3; }
				idVec3 v( bitsToFloat( x ), bitsToFloat( y ), bitsToFloat( z ) );
				hp.w->AddPoint( v );
			}
			g_areas[area].push_back( hp );
		}
	}
	fclose( in );

	idPVS pvs;
	pvs.Init();
	for ( int i = 0; i < numAreas; i++ ) {
		pvsHandle_t h = pvs.SetupCurrentPVS( i, PVS_ALL_PORTALS_OPEN );
		fprintf( g_out, "PVS %d ", i );
		for ( int j = 0; j < numAreas; j++ ) {
			fputc( pvs.InCurrentPVS( h, j ) ? '1' : '0', g_out );
		}
		fputc( 10, g_out );
		pvs.FreeCurrentPVS( h );
	}
	fclose( g_out );
	return 0;
}
