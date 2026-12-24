// Issue #255 (Doom 3, the AI that fights, T4): the part of the game that the REAL idAASLocal needs (gameLocal.Printf,
// Warning, Error) and the PVS of the game that idAASFindAttackPosition asks, as fakes. Written for this repository (GPL v2
// or later). Build-Harness-AIMove.ps1 puts this text in precompiled.h of the harness, after AAS.h and AAS_local.h; the
// driver is harness_aimove.cpp.
#include "bv/Box.h"
#include "geometry/Winding2D.h"
#include "containers/Queue.h"
#include "containers/LinkList.h"
#include <vector>

#define MIN_WORLD_COORD ( -128 * 1024 )

extern FILE *g_out;
void HPrintVector( const idVec3 &v );

typedef struct { int i; unsigned int h; } pvsHandle_t;

// gameLocal.pvs: the areas of a box are one area, the answers of InCurrentPVS come from the scenario (default true)
class HPvs {
public:
	std::vector<int> results;
	int GetPVSAreas( const idBounds &bounds, int *areas, int maxAreas ) const {
		fprintf( g_out, "PVSAREAS" ); HPrintVector( bounds[0] ); HPrintVector( bounds[1] ); fprintf( g_out, "\n" );
		areas[0] = 0;
		return 1;
	}
	pvsHandle_t SetupCurrentPVS( const int *sourceAreas, const int numSourceAreas ) const {
		pvsHandle_t h;
		fprintf( g_out, "PVSSETUP\n" ); h.i = 0; h.h = 0;
		return h;
	}
	bool InCurrentPVS( const pvsHandle_t handle, const int *targetAreas, int numTargetAreas ) {
		bool r = true;
		if ( !results.empty() ) { r = results[0] != 0; results.erase( results.begin() ); }
		fprintf( g_out, "PVSTEST %d\n", r ? 1 : 0 );
		return r;
	}
	void FreeCurrentPVS( pvsHandle_t handle ) const { fprintf( g_out, "PVSFREE\n" ); }
};

class idGameLocal {
public:
	int time;
	int msec;
	HPvs pvs;
	idGameLocal( void ) : time( 0 ), msec( 16 ) {}
	void Printf( const char *fmt, ... );
	void Warning( const char *fmt, ... );
	void Error( const char *fmt, ... );
};
extern idGameLocal gameLocal;
