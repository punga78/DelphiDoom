// Issue #255 (Doom 3, the smoke of the game): driver of the parity harness of idSmokeParticles. Written for this repository (GPL v2
// or later). It is linked with the REAL idlib (built as in Tools\Verifica\108, with idMath::FtoiFast as rintf: the round to nearest
// of fistp) and with the REAL code that Build-Harness-Smoke.ps1 cuts out of Reference\doom3\neo at build time and puts where the
// @@...@@ markers are (nothing of Doom 3 is stored in the repository):
//   framework\DeclTable.h, DeclTable.cpp, DeclParticle.h, DeclParticle.cpp      whole
//   game\SmokeParticles.h, SmokeParticles.cpp                                     whole
// The declaration base, the declaration manager, the material, gameLocal, the render model, the model manager and the render world
// are fakes with the members the real code uses.
//
// Usage: harness_smoke.exe <scenario.scn> <golden.txt>
//
// SCENARIO ('#' lines and empty lines are skipped outside a declaration):
//   decl table|particle <name>     a declaration: the lines up to 'end' are its text (after "<type> <name>"), parsed at 'end'
//   end
//   init | shutdown                idSmokeParticles::Init, Shutdown
//   time <ms>                      gameLocal.time
//   newframe 0|1                   gameLocal.isNewFrame
//   client <n>                     gameLocal.localClientNum
//   emit <name>|null <start> <diversity> o0 o1 o2 a0 .. a8
//                                  EmitSmoke of the particle declaration (null: no declaration)
//   free                           FreeSmokes
//   update <viewtime>|noview <force 0|1> v0 .. v8
//                                  UpdateRenderEntity with a view (its time, forceUpdate and axis) or without one; then the surfaces
//   dump                           the active stages and their smokes, head first
//   count                          only the counts
// GOLDEN (floats as their bits, %08X):
//   emit ... ret=<0|1>, print <text>, free, update ... ret=<0|1> surfaces=<n> then 'surf', ' v', ' idx' as the particle harness,
//   dump: 'smokes active=<n> stages=<n> free=<n>' then 'stage <k> <particle>#<stage> count=<n>' and ' smoke index=<i>
//   start=<t> seed=<s> origin=<3> axis=<9>'
#include "../idlib/precompiled.h"
#pragma hdrstop
#include "../idlib/math/Simd_Generic.h"

// the collision harness of 108 has an idMaterial, an idDeclManager, a reduced srfTriangles_t, modelSurface_t and idRenderModel of
// its own: the ones of this harness get other names
#define idMaterial HMaterial
#define idDeclManager HDeclManager
#define declManager hDeclManager
#define srfTriangles_s sSrfTriangles_s
#define srfTriangles_t sSrfTriangles_t
#define modelSurface_s sModelSurface_s
#define modelSurface_t sModelSurface_t
#define idRenderModel SRenderModel
#define idRenderWorld SRenderWorld
#define idRenderModelManager SRenderModelManager
#define renderModelManager sRenderModelManager
#define gameRenderWorld sGameRenderWorld
#define gameLocal sGameLocal

static FILE *g_out;

// ------------------------------------------------------------------------------------------ declarations (fakes)

typedef enum {
	DECL_TABLE = 0, DECL_MATERIAL, DECL_SKIN, DECL_SOUND, DECL_ENTITYDEF, DECL_MODELDEF, DECL_FX, DECL_PARTICLE,
	DECL_AF, DECL_PDA, DECL_VIDEO, DECL_AUDIO, DECL_EMAIL, DECL_MODELEXPORT, DECL_MAPDEF
} declType_t;
const int DECL_LEXER_FLAGS	=	LEXFL_NOSTRINGCONCAT | LEXFL_NOSTRINGESCAPECHARS | LEXFL_ALLOWPATHNAMES |
								LEXFL_ALLOWMULTICHARLITERALS | LEXFL_ALLOWBACKSLASHSTRINGCONCAT | LEXFL_NOFATALERRORS;

class idDecl {
public:
	idDecl( void ) : recursion( 0 ) {}
	virtual ~idDecl( void ) {}
	const char *GetName( void ) const { return name.c_str(); }
	const char *GetFileName( void ) const { return "test.decl"; }
	int GetLineNum( void ) const { return 1; }
	void SetText( const char *t ) { text = t; }
	bool ReplaceSourceFileText( void ) { return true; }
	void MakeDefault( void ) {
		if ( ++recursion > 100 ) { recursion = 0; common->Error( "recursion" ); }
		FreeData();
		const char *d = DefaultDefinition();
		Parse( d, (int)strlen( d ) );
		--recursion;
	}
	virtual size_t Size( void ) const { return 0; }
	virtual const char *DefaultDefinition( void ) const { return "{ }"; }
	virtual bool Parse( const char *t, const int l ) { return true; }
	virtual void FreeData( void ) {}
	virtual void List( void ) const {}
	virtual void Print( void ) const {}
	idStr name, text;
	int recursion;
};

class HMaterial : public idDecl {};

#define MAX_DECLS 1024
static idDecl *g_decls[MAX_DECLS];
static int g_declTypes[MAX_DECLS];
static int g_numDecls;

static idDecl *LookupDecl( int type, const char *name ) {
	for ( int i = 0; i < g_numDecls; i++ ) {
		if ( g_declTypes[i] == type && idStr::Icmp( g_decls[i]->GetName(), name ) == 0 ) {
			return g_decls[i];
		}
	}
	return NULL;
}
static void AddDecl( int type, idDecl *decl ) {
	if ( g_numDecls >= MAX_DECLS ) { fprintf( stderr, "too many declarations\n" ); exit( 3 ); }
	g_declTypes[g_numDecls] = type;
	g_decls[g_numDecls++] = decl;
}

class HDeclManager {
public:
	void CreateNewDecl( declType_t, const char *, const char * ) {}
	const idDecl *FindType( declType_t type, const char *name, bool makeDefault = true ) {
		idDecl *d = LookupDecl( type, name );
		if ( d || !makeDefault ) {
			return d;
		}
		d = ( type == DECL_MATERIAL ) ? new HMaterial : new idDecl;
		d->name = name;
		AddDecl( type, d );
		return d;
	}
	const HMaterial *FindMaterial( const char *name, bool makeDefault = true ) {
		return static_cast<const HMaterial *>( FindType( DECL_MATERIAL, name, makeDefault ) );
	}
};
static HDeclManager theDeclManager;
HDeclManager *hDeclManager = &theDeclManager;

// renderEntity_t and renderView_t: the members the particles and the smoke use
class SRenderModel;
struct renderEntity_s;
struct renderView_s;
typedef bool ( *deferredEntityCallback_t )( struct renderEntity_s *, const struct renderView_s * );
struct renderEntity_s {
	SRenderModel *hModel;
	idBounds bounds;
	deferredEntityCallback_t callback;
	idMat3 axis;
	float shaderParms[12];
	int noShadow;
};
struct renderView_s { idMat3 viewaxis; int time; bool forceUpdate; };
const int SHADERPARM_RED				= 0;
const int SHADERPARM_GREEN				= 1;
const int SHADERPARM_BLUE				= 2;
const int SHADERPARM_TIMEOFFSET			= 4;
const int SHADERPARM_DIVERSITY			= 5;
const int SHADERPARM_PARTICLE_STOPTIME	= 8;
const int USERCMD_MSEC					= 16;

// ------------------------------------------------------------------------------------------ the real declarations

@@TABLE_H@@

@@PARTICLE_H@@

@@TABLE_CPP@@

@@PARTICLE_CPP@@

// ------------------------------------------------------------------------------------------ the render model, the world (fakes)

typedef int glIndex_t;
typedef struct srfTriangles_s {
	idBounds bounds;
	int numVerts;
	idDrawVert *verts;
	int numIndexes;
	glIndex_t *indexes;
} srfTriangles_t;

typedef struct modelSurface_s {
	int id;
	const HMaterial *shader;
	srfTriangles_t *geometry;
} modelSurface_t;

class SRenderModel {
public:
	idList<modelSurface_t> surfaces;
	idStr name;
	void Clear( void ) {
		for ( int i = 0; i < surfaces.Num(); i++ ) { FreeSurfaceTriangles( surfaces[i].geometry ); }
		surfaces.Clear();
	}
	void InitEmpty( const char *n ) { Clear(); name = n; }
	srfTriangles_t *AllocSurfaceTriangles( int numVerts, int numIndexes ) const {
		srfTriangles_t *t = new srfTriangles_t;
		memset( t, 0, sizeof( *t ) );
		t->verts = new idDrawVert[numVerts > 0 ? numVerts : 1];
		t->indexes = new glIndex_t[numIndexes > 0 ? numIndexes : 1];
		return t;
	}
	void FreeSurfaceTriangles( srfTriangles_t *t ) const { delete[] t->verts; delete[] t->indexes; delete t; }
	void AddSurface( modelSurface_t surf ) { surfaces.Append( surf ); }
};

class SRenderModelManager {
public:
	SRenderModel *AllocModel( void ) { return new SRenderModel; }
	void FreeModel( SRenderModel *m ) { m->Clear(); delete m; }
};
static SRenderModelManager theModelManager;
SRenderModelManager *sRenderModelManager = &theModelManager;

class SRenderWorld {
public:
	SRenderWorld( void ) : next( 0 ) {}
	int AddEntityDef( const renderEntity_s * ) { fprintf( g_out, "world add %d\n", next ); return next++; }
	void FreeEntityDef( int h ) { fprintf( g_out, "world free %d\n", h ); }
	int next;
};
static SRenderWorld theWorld;
SRenderWorld *sGameRenderWorld = &theWorld;

class idSmokeParticles;
class SGameLocal {
public:
	SGameLocal( void ) : isNewFrame( true ), localClientNum( 0 ), time( 0 ), smokeParticles( NULL ) {}
	void Printf( const char *fmt, ... ) {
		char text[1024];
		va_list ap;
		va_start( ap, fmt );
		idStr::vsnPrintf( text, sizeof( text ), fmt, ap );
		va_end( ap );
		int len = (int)strlen( text );
		while ( len > 0 && text[len - 1] == '\n' ) text[--len] = 0;
		fprintf( g_out, "print %s\n", text );
	}
	void Error( const char *fmt, ... ) { fprintf( g_out, "error %s\n", fmt ); fclose( g_out ); exit( 4 ); }
	bool isNewFrame;
	int localClientNum;
	int time;
	idSmokeParticles *smokeParticles;
};
static SGameLocal theGame;
#define sGameLocal theGame

// ------------------------------------------------------------------------------------------ the real smoke

#define private public
@@SMOKE_H@@
#undef private

@@SMOKE_CPP@@

// ------------------------------------------------------------------------------------------ driver

static void PrintFloat( float f ) { unsigned int u; memcpy( &u, &f, 4 ); fprintf( g_out, "%08X", u ); }
static void PrintFloats( const float *f, int n ) {
	for ( int i = 0; i < n; i++ ) { if ( i ) fputc( ',', g_out ); PrintFloat( f[i] ); }
}
static void PrintBounds( const idBounds &b ) { PrintFloats( b[0].ToFloatPtr(), 3 ); fputc( ',', g_out ); PrintFloats( b[1].ToFloatPtr(), 3 ); }

static char g_text[1 << 20];
static idSmokeParticles *g_smoke;

static void ParseDecl( const char *type, const char *name ) {
	idDecl *d;
	int typeNum;
	if ( strcmp( type, "table" ) == 0 ) { d = new idDeclTable; typeNum = DECL_TABLE; }
	else if ( strcmp( type, "particle" ) == 0 ) { d = new idDeclParticle; typeNum = DECL_PARTICLE; }
	else { fprintf( stderr, "unknown type %s\n", type ); exit( 3 ); }
	d->name = name;
	AddDecl( typeNum, d );
	bool ret = d->Parse( g_text, (int)strlen( g_text ) );
	fprintf( g_out, "decl %s %s ret=%d\n", type, name, ret ? 1 : 0 );
}

static const char *StageName( const idParticleStage *stage ) {
	static char text[300];
	for ( int i = 0; i < g_numDecls; i++ ) {
		if ( g_declTypes[i] != DECL_PARTICLE ) continue;
		const idDeclParticle *p = static_cast<const idDeclParticle *>( g_decls[i] );
		for ( int k = 0; k < p->stages.Num(); k++ ) {
			if ( p->stages[k] == stage ) { sprintf( text, "%s#%d", p->GetName(), k ); return text; }
		}
	}
	return "?";
}

static void Dump( bool smokes ) {
	int numFree = 0;
	for ( singleSmoke_t *s = g_smoke->freeSmokes; s; s = s->next ) numFree++;
	fprintf( g_out, "smokes active=%d stages=%d free=%d\n", g_smoke->numActiveSmokes, g_smoke->activeStages.Num(), numFree );
	for ( int i = 0; i < g_smoke->activeStages.Num(); i++ ) {
		const activeSmokeStage_t &a = g_smoke->activeStages[i];
		int count = 0;
		for ( singleSmoke_t *s = a.smokes; s; s = s->next ) count++;
		fprintf( g_out, "stage %d %s count=%d\n", i, StageName( a.stage ), count );
		if ( !smokes ) continue;
		for ( singleSmoke_t *s = a.smokes; s; s = s->next ) {
			fprintf( g_out, " smoke index=%d start=%d seed=%d origin=", s->index, s->privateStartTime, s->random.GetSeed() );
			PrintFloats( s->origin.ToFloatPtr(), 3 );
			fprintf( g_out, " axis=" );
			PrintFloats( s->axis.ToFloatPtr(), 9 );
			fprintf( g_out, "\n" );
		}
	}
}

static void Emit( char **tok, int n ) {
	if ( n != 1 + 3 + 3 + 9 ) { fprintf( stderr, "bad emit line (%d words)\n", n ); exit( 3 ); }
	const idDeclParticle *p = NULL;
	if ( strcmp( tok[1], "null" ) != 0 ) {
		p = static_cast<const idDeclParticle *>( LookupDecl( DECL_PARTICLE, tok[1] ) );
		if ( !p ) { fprintf( stderr, "no particle %s\n", tok[1] ); exit( 3 ); }
	}
	int start = atoi( tok[2] );
	float diversity = (float)atof( tok[3] );
	idVec3 origin( (float)atof( tok[4] ), (float)atof( tok[5] ), (float)atof( tok[6] ) );
	idMat3 axis;
	float *a = axis.ToFloatPtr();
	for ( int i = 0; i < 9; i++ ) a[i] = (float)atof( tok[7 + i] );
	bool ret = g_smoke->EmitSmoke( p, start, diversity, origin, axis );
	fprintf( g_out, "emit %s %d time=%d ret=%d\n", tok[1], start, theGame.time, ret ? 1 : 0 );
}

static void Update( char **tok, int n ) {
	if ( n != 1 + 2 + 9 ) { fprintf( stderr, "bad update line (%d words)\n", n ); exit( 3 ); }
	renderView_s view;
	memset( &view, 0, sizeof( view ) );
	bool hasView = strcmp( tok[1], "noview" ) != 0;
	if ( hasView ) view.time = atoi( tok[1] );
	view.forceUpdate = atoi( tok[2] ) != 0;
	float *va = view.viewaxis.ToFloatPtr();
	for ( int i = 0; i < 9; i++ ) va[i] = (float)atof( tok[3 + i] );
	renderEntity_s *ent = &g_smoke->renderEntity;
	bool ret = idSmokeParticles::ModelCallback( ent, hasView ? &view : NULL );
	SRenderModel *m = ent->hModel;
	fprintf( g_out, "update %s %d time=%d ret=%d surfaces=%d\n", tok[1], view.forceUpdate ? 1 : 0, theGame.time, ret ? 1 : 0,
		m ? m->surfaces.Num() : -1 );
	if ( !m ) return;
	for ( int i = 0; i < m->surfaces.Num(); i++ ) {
		const modelSurface_t &surf = m->surfaces[i];
		const srfTriangles_t *tri = surf.geometry;
		fprintf( g_out, "surf %d mat=%s verts=%d indexes=%d bounds=", surf.id, surf.shader->GetName(), tri->numVerts, tri->numIndexes );
		PrintBounds( tri->bounds );
		fprintf( g_out, "\n" );
		for ( int k = 0; k < tri->numVerts; k++ ) {
			const idDrawVert &v = tri->verts[k];
			fprintf( g_out, " v %d xyz=", k );
			PrintFloats( v.xyz.ToFloatPtr(), 3 );
			fprintf( g_out, " st=" );
			PrintFloats( v.st.ToFloatPtr(), 2 );
			fprintf( g_out, " col=%d,%d,%d,%d\n", v.color[0], v.color[1], v.color[2], v.color[3] );
		}
		fprintf( g_out, " idx" );
		for ( int k = 0; k < tri->numIndexes; k++ ) fprintf( g_out, " %d", tri->indexes[k] );
		fprintf( g_out, "\n" );
	}
}

int main( int argc, char **argv ) {
	if ( argc < 3 ) { fprintf( stderr, "usage: harness_smoke <scenario> <golden>\n" ); return 2; }
	static idSIMD_Generic generic;
	SIMDProcessor = &generic;
	idMath::Init();
	// the lexer wants these (as the driver of Tools\Verifica\108)
	Swap_Init();
	idStr::InitMemory();
	idLib::sys = sys;
	idLib::common = common;
	idLib::fileSystem = fileSystem;
	FILE *in = fopen( argv[1], "rb" );
	if ( !in ) { fprintf( stderr, "cannot read %s\n", argv[1] ); return 2; }
	g_out = fopen( argv[2], "wb" );
	if ( !g_out ) { fprintf( stderr, "cannot write %s\n", argv[2] ); return 2; }
	g_smoke = new idSmokeParticles;
	theGame.smokeParticles = g_smoke;
	static char line[65536];
	char type[64], name[256];
	bool inDecl = false;
	while ( fgets( line, sizeof( line ), in ) ) {
		int len = (int)strlen( line );
		while ( len > 0 && ( line[len - 1] == '\n' || line[len - 1] == '\r' ) ) line[--len] = 0;
		if ( inDecl ) {
			if ( strcmp( line, "end" ) == 0 ) { ParseDecl( type, name ); inDecl = false; continue; }
			strcat( g_text, line );
			strcat( g_text, "\n" );
			continue;
		}
		if ( len == 0 || line[0] == '#' ) continue;
		char *tok[64];
		int n = 0;
		for ( char *t = strtok( line, " \t" ); t && n < 64; t = strtok( NULL, " \t" ) ) tok[n++] = t;
		if ( n == 0 ) continue;
		if ( strcmp( tok[0], "decl" ) == 0 && n == 3 ) {
			strcpy( type, tok[1] );
			strcpy( name, tok[2] );
			sprintf( g_text, "%s %s\n", type, name );
			inDecl = true;
		} else if ( strcmp( tok[0], "init" ) == 0 ) {
			g_smoke->Init();
			fprintf( g_out, "init\n" );
		} else if ( strcmp( tok[0], "shutdown" ) == 0 ) {
			g_smoke->Shutdown();
			fprintf( g_out, "shutdown\n" );
		} else if ( strcmp( tok[0], "time" ) == 0 && n == 2 ) {
			theGame.time = atoi( tok[1] );
		} else if ( strcmp( tok[0], "newframe" ) == 0 && n == 2 ) {
			theGame.isNewFrame = atoi( tok[1] ) != 0;
		} else if ( strcmp( tok[0], "client" ) == 0 && n == 2 ) {
			theGame.localClientNum = atoi( tok[1] );
		} else if ( strcmp( tok[0], "emit" ) == 0 ) {
			Emit( tok, n );
		} else if ( strcmp( tok[0], "free" ) == 0 ) {
			g_smoke->FreeSmokes();
			fprintf( g_out, "free time=%d\n", theGame.time );
		} else if ( strcmp( tok[0], "update" ) == 0 ) {
			Update( tok, n );
		} else if ( strcmp( tok[0], "dump" ) == 0 ) {
			Dump( true );
		} else if ( strcmp( tok[0], "count" ) == 0 ) {
			Dump( false );
		} else {
			fprintf( stderr, "unknown command %s\n", tok[0] );
			return 3;
		}
	}
	fclose( in );
	fclose( g_out );
	return 0;
}
