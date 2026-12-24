// Issue #255 (Doom 3, the save games, T16 slice 1): driver of the parity harness of idSaveGame and idRestoreGame. Written for this
// repository (GPL v2 or later). It is linked with the REAL idlib and the REAL framework\File.cpp (idFile, idFile_Memory: the build of
// Tools\Verifica\108) and with the REAL bodies that Build-Harness-SaveGame.ps1 cuts out of Reference\doom3\neo\game\gamesys\SaveGame.cpp
// at build time and puts where the BODIES marker is (nothing of Doom 3 is stored in the repository): the constructors, Close,
// WriteObjectList, CallSave_r, AddObject, the writers and readers of the basic types, of the strings, of the dictionaries, of the
// object references, of the materials, of usercmd_t, contactInfo_t, trace_t and idTraceModel, CreateObjects, RestoreObjects,
// DeleteObjects, Error, CallRestore_r and the build number. The class declarations are the REAL SaveGame.h.
// idClass and idTypeInfo are fakes with the members the real code uses (classname, super, CreateInstance, Save, Restore, GetClass);
// the classes of the scenarios are:
//   idClass                       Save/Restore of idClass (nothing)
//   hA      : idClass             Save: WriteInt( a ), WriteObject( link ); Restore reads them
//   hB      : hA                  no Save/Restore of its own (the same member pointers as hA: CallSave_r skips the level)
//   hC      : hB                  Save: WriteFloat( c ), WriteString( name ); Restore reads them
//   hEntity : idEntity : idClass  Save: WriteInt( a ); RestoreObjects calls UpdateVisuals and Present (they print a line)
// gameSoundWorld and idClipModel::SaveTraceModels/RestoreTraceModels write and read nothing; gameLocal.DPrintf prints a line;
// gameLocal.Error prints a line and leaves the command (a C++ exception).
//
// Usage: harness_savegame.exe <scenario.scn> <golden.txt>
//
// SCENARIO (one command per line, '#' and empty lines skipped, every command echoed as "CMD <line>"); numbers are decimal, a float
// is atof made a float, or "x" and its 8 hex digits for the exact bits:
//   save                              a new idFile_Memory and a new idSaveGame on it (the old ones are deleted)
//   int|joint|short|byte|schar v      WriteInt, WriteJoint, WriteShort, WriteByte, WriteSignedChar
//   float f | bool 0/1                WriteFloat, WriteBool
//   string [text]                     WriteString of the rest of the line (empty without text)
//   vec2|vec3|vec4|vec6 f..           WriteVec2 .. WriteVec6
//   bounds f*6 | mat3 f*9 | angles f*3   WriteBounds, WriteMat3, WriteAngles
//   winding n f*5n                    WriteWinding of n points (x y z s t)
//   material [name]                   WriteMaterial: the material of that name (NULL without a name)
//   usercmd v*15                      WriteUsercmd (gameFrame gameTime duplicateCount buttons forward right up a0 a1 a2 mx my impulse flags sequence)
//   trace fraction e*3 axis*9 type p*3 n*3 dist contents material|- modelFeature trmFeature entityNum id    WriteTrace
//   tracemodel box f*6 | tracemodel octahedron f*6   WriteTraceModel of an idTraceModel (no cylinder: the sinf/cosf of the
//                                     harness runtime differ by one bit from the x87 of the port in a vertex)
//   buildnumber v                     WriteBuildNumber (the argument is not used: BUILD_NUMBER is written)
//   dictset k v | dictdel k | dictclear   change the dictionary of the scenario
//   dict | nulldict                   WriteDict of the dictionary, WriteDict( NULL )
//   new id class                      a new object of the class (kept by the scenario until "free")
//   seta id v | setc id f | setname id text | link id id2|-    set the fields of an object
//   add id                            AddObject
//   objectlist                        WriteObjectList
//   object id|-                       WriteObject (- = NULL)
//   static id                         WriteStaticObject
//   close                             idSaveGame::Close (CallSave_r of every object of the list)
//   dump                              BYTES <length> and the bytes written so far, 32 per HEX line
//   restore                           a new idRestoreGame on an idFile_Memory that reads the bytes written
//   rint|rjoint|rshort|rbyte|rschar|rfloat|rbool|rstring|rvec2|rvec3|rvec4|rvec6|rbounds|rmat3|rangles|rwinding|rmaterial|
//   rusercmd|rtrace|rtracemodel|rbuildnumber                          read and print
//   rdict                             ReadDict into the dictionary of the scenario, then print it
//   createobjects                     CreateObjects (prints CREATED <index> <class>)
//   restoreobjects                    RestoreObjects
//   robject                           ReadObject (prints the index of the restored object, or NULL)
//   rstatic id                        ReadStaticObject into the object of the scenario
//   state                             the fields of every object of the scenario and of every restored object
//   deleteobjects                     DeleteObjects
//   free                              deletes the objects of the scenario
// GOLDEN (floats as their bits, %08X): CMD, BYTES, HEX, INT, FLOAT, BOOL, STRING, VEC, BOUNDS, MAT3, ANGLES, WINDING, MATERIAL,
// USERCMD, TRACE, TRACEMODEL, BUILD, DICT, KV, CREATED, OBJECT, STATE, PRESENT, DPRINT, ERROR, UNKNOWN.
#include "../idlib/precompiled.h"
#pragma hdrstop
#include "../cm/CollisionModel.h"

static FILE *g_golden;

typedef enum { INVALID_JOINT = -1 } jointHandle_t;

// the declarations the real SaveGame.h names
struct renderEntity_s; typedef struct renderEntity_s renderEntity_t;
struct renderLight_s; typedef struct renderLight_s renderLight_t;
struct refSound_s; typedef struct refSound_s refSound_t;
struct renderView_s; typedef struct renderView_s renderView_t;
class idDeclSkin;
class idDeclParticle;
class idDeclFX;
class idSoundShader;
class idDeclModelDef;
class idUserInterface;

@@USERCMD@@

class idSaveGame;
class idRestoreGame;
class idClass;

class idTypeInfo {
public:
	const char *				classname;
	const char *				superclass;
	idClass *					( *CreateInstance )( void );
	void						( idClass::*Save )( idSaveGame *savefile ) const;
	void						( idClass::*Restore )( idRestoreGame *savefile );
	idTypeInfo *				super;
};

class idClass {
public:
	static idTypeInfo			Type;
	virtual						~idClass() {}
	virtual idTypeInfo *		GetType( void ) const { return &Type; }
	const char *				GetClassname( void ) const { return GetType()->classname; }
	bool						IsType( const idTypeInfo &c ) const { for ( const idTypeInfo *t = GetType(); t; t = t->super ) { if ( t == &c ) return true; } return false; }
	void						Save( idSaveGame *savefile ) const {}
	void						Restore( idRestoreGame *savefile ) {}
	static idTypeInfo *			GetClass( const char *name );
	static idClass *			CreateInstance( void );
};

class idClipModel {
public:
	static void					SaveTraceModels( idSaveGame *savefile ) {}
	static void					RestoreTraceModels( idRestoreGame *savefile ) {}
	void						Save( idSaveGame *savefile ) const {}
	void						Restore( idRestoreGame *savefile ) {}
};

class idSoundWorldHarness {
public:
	void						WriteToSaveGame( idFile *savefile ) {}
	void						ReadFromSaveGame( idFile *savefile ) {}
	void						StopAllSounds( void ) {}
};
static idSoundWorldHarness gameSoundWorldImpl;
static idSoundWorldHarness *gameSoundWorld = &gameSoundWorldImpl;

class idGameLocalHarness {
public:
	void DPrintf( const char *fmt, ... ) {
		char text[ 1024 ]; va_list a; va_start( a, fmt ); vsprintf( text, fmt, a ); va_end( a );
		int n = (int) strlen( text ); while ( n > 0 && text[ n - 1 ] == '\n' ) text[ --n ] = 0;
		fprintf( g_golden, "DPRINT %s\n", text );
	}
	void Error( const char *fmt, ... ) {
		char text[ 1024 ]; va_list a; va_start( a, fmt ); vsprintf( text, fmt, a ); va_end( a );
		int n = (int) strlen( text ); while ( n > 0 && text[ n - 1 ] == '\n' ) text[ --n ] = 0;
		fprintf( g_golden, "ERROR %s\n", text );
		throw 1;
	}
	int time;
};
static idGameLocalHarness gameLocal;

#include "../game/gamesys/SaveGame.h"

// ------------------------------------------------------------------------------------------ the classes of the scenarios

// every object made by CreateInstance, in order (the restored objects of the scenario)
static idList<idClass *> created;

class hA : public idClass {
public:
	static idTypeInfo			Type;
	virtual idTypeInfo *		GetType( void ) const { return &Type; }
	static idClass *			CreateInstance( void );
	int							a;
	idClass *					link;
	hA() : a( 0 ), link( NULL ) {}
	void Save( idSaveGame *savefile ) const { savefile->WriteInt( a ); savefile->WriteObject( link ); }
	void Restore( idRestoreGame *savefile ) { savefile->ReadInt( a ); savefile->ReadObject( link ); }
};
class hB : public hA {
public:
	static idTypeInfo			Type;
	virtual idTypeInfo *		GetType( void ) const { return &Type; }
	static idClass *			CreateInstance( void );
};
class hC : public hB {
public:
	static idTypeInfo			Type;
	virtual idTypeInfo *		GetType( void ) const { return &Type; }
	static idClass *			CreateInstance( void );
	float						c;
	idStr						name;
	hC() : c( 0.0f ) {}
	void Save( idSaveGame *savefile ) const { savefile->WriteFloat( c ); savefile->WriteString( name ); }
	void Restore( idRestoreGame *savefile ) { savefile->ReadFloat( c ); savefile->ReadString( name ); }
};
class idEntity : public idClass {
public:
	static idTypeInfo			Type;
	virtual idTypeInfo *		GetType( void ) const { return &Type; }
	static idClass *			CreateInstance( void );
	int							a;
	idEntity() : a( 0 ) {}
	void Save( idSaveGame *savefile ) const { savefile->WriteInt( a ); }
	void Restore( idRestoreGame *savefile ) { savefile->ReadInt( a ); }
	void UpdateVisuals( void ) { fprintf( g_golden, "PRESENT UpdateVisuals %d\n", a ); }
	void Present( void ) { fprintf( g_golden, "PRESENT Present %d\n", a ); }
};

idClass *idClass::CreateInstance( void ) { idClass *o = new idClass; created.Append( o ); return o; }
idClass *hA::CreateInstance( void ) { idClass *o = new hA; created.Append( o ); return o; }
idClass *hB::CreateInstance( void ) { idClass *o = new hB; created.Append( o ); return o; }
idClass *hC::CreateInstance( void ) { idClass *o = new hC; created.Append( o ); return o; }
idClass *idEntity::CreateInstance( void ) { idClass *o = new idEntity; created.Append( o ); return o; }

typedef void ( idClass::*saveFunc_t )( idSaveGame * ) const;
typedef void ( idClass::*restoreFunc_t )( idRestoreGame * );
idTypeInfo idClass::Type = { "idClass", "", idClass::CreateInstance, ( saveFunc_t )&idClass::Save, ( restoreFunc_t )&idClass::Restore, NULL };
idTypeInfo hA::Type = { "hA", "idClass", hA::CreateInstance, ( saveFunc_t )&hA::Save, ( restoreFunc_t )&hA::Restore, &idClass::Type };
idTypeInfo hB::Type = { "hB", "hA", hB::CreateInstance, ( saveFunc_t )&hB::Save, ( restoreFunc_t )&hB::Restore, &hA::Type };
idTypeInfo hC::Type = { "hC", "hB", hC::CreateInstance, ( saveFunc_t )&hC::Save, ( restoreFunc_t )&hC::Restore, &hB::Type };
idTypeInfo idEntity::Type = { "hEntity", "idClass", idEntity::CreateInstance, ( saveFunc_t )&idEntity::Save, ( restoreFunc_t )&idEntity::Restore, &idClass::Type };

idTypeInfo *idClass::GetClass( const char *name ) {
	idTypeInfo *types[] = { &idClass::Type, &hA::Type, &hB::Type, &hC::Type, &idEntity::Type };
	for ( int i = 0; i < 5; i++ ) {
		if ( idStr::Cmp( types[ i ]->classname, name ) == 0 ) {
			return types[ i ];
		}
	}
	return NULL;
}

// BUILD_NUMBER of framework\BuildVersion.h (the line is cut out of the source)
@@BUILDVERSION@@

// the REAL bodies
@@BODIES@@

// ------------------------------------------------------------------------------------------ the driver

static void F( float f ) { unsigned int u; memcpy( &u, &f, 4 ); fprintf( g_golden, " %08X", u ); }
static void V( const idVec3 &v ) { F( v.x ); F( v.y ); F( v.z ); }

static char tok[ 128 ][ 128 ];
static int ntok = 0;
static char rest[ 2048 ];
static float Wf( int i ) {
	if ( tok[ i ][ 0 ] == 'x' ) { unsigned int u = (unsigned int) strtoul( tok[ i ] + 1, NULL, 16 ); float f; memcpy( &f, &u, 4 ); return f; }
	return (float) atof( tok[ i ] );
}
static int Wi( int i ) { return atoi( tok[ i ] ); }
static idVec3 Wv( int i ) { return idVec3( Wf( i ), Wf( i + 1 ), Wf( i + 2 ) ); }

static idFile_Memory *writeFile = NULL;
static idSaveGame *saveGame = NULL;
static idFile_Memory *readFile = NULL;
static idRestoreGame *restoreGame = NULL;
static idDict dict;
static idStrList objectIds;
static idList<idClass *> objects;
static idList<idMaterial *> materials;

static idClass *Obj( const char *id ) {
	if ( idStr::Cmp( id, "-" ) == 0 ) return NULL;
	int i = objectIds.FindIndex( id );
	if ( i < 0 ) { fprintf( g_golden, "UNKNOWN object %s\n", id ); return NULL; }
	return objects[ i ];
}

static const idMaterial *Material( const char *name ) {
	if ( idStr::Cmp( name, "-" ) == 0 || name[ 0 ] == 0 ) return NULL;
	idMaterial *m = new idMaterial( name, 0, CT_FRONT_SIDED, false );
	materials.Append( m );
	return m;
}

static void PrintObjectRef( const char *tag, idClass *o ) {
	int i = created.FindIndex( o );
	if ( o == NULL ) { fprintf( g_golden, "%s NULL\n", tag ); return; }
	if ( i >= 0 ) { fprintf( g_golden, "%s restored %d %s\n", tag, i + 1, o->GetClassname() ); return; }
	i = objects.FindIndex( o );
	fprintf( g_golden, "%s scenario %s %s\n", tag, i >= 0 ? objectIds[ i ].c_str() : "?", o->GetClassname() );
}

static void PrintState( const char *who, int index, idClass *o ) {
	fprintf( g_golden, "STATE %s %d %s", who, index, o->GetClassname() );
	if ( o->IsType( hA::Type ) ) {
		hA *h = static_cast<hA *>( o );
		fprintf( g_golden, " a %d", h->a );
		int li = created.FindIndex( h->link );
		if ( h->link == NULL ) fprintf( g_golden, " link NULL" );
		else if ( li >= 0 ) fprintf( g_golden, " link restored %d", li + 1 );
		else { li = objects.FindIndex( h->link ); fprintf( g_golden, " link scenario %s", li >= 0 ? objectIds[ li ].c_str() : "?" ); }
	}
	if ( o->IsType( hC::Type ) ) {
		hC *h = static_cast<hC *>( o );
		fprintf( g_golden, " c" ); F( h->c );
		fprintf( g_golden, " name '%s'", h->name.c_str() );
	}
	if ( o->IsType( idEntity::Type ) ) {
		fprintf( g_golden, " a %d", static_cast<idEntity *>( o )->a );
	}
	fprintf( g_golden, "\n" );
}

static void PrintTrace( const trace_t &t ) {
	fprintf( g_golden, "TRACE" ); F( t.fraction ); V( t.endpos );
	for ( int i = 0; i < 3; i++ ) V( t.endAxis[ i ] );
	fprintf( g_golden, " %d", (int) t.c.type ); V( t.c.point ); V( t.c.normal ); F( t.c.dist );
	fprintf( g_golden, " %d %s %d %d %d %d\n", t.c.contents, t.c.material ? t.c.material->GetName() : "NULL", t.c.modelFeature,
		t.c.trmFeature, t.c.entityNum, t.c.id );
}

static void PrintTraceModel( const idTraceModel &t ) {
	fprintf( g_golden, "TRACEMODEL %d %d %d %d", (int) t.type, t.numVerts, t.numEdges, t.numPolys );
	V( t.offset ); V( t.bounds[ 0 ] ); V( t.bounds[ 1 ] ); fprintf( g_golden, " %d\n", t.isConvex ? 1 : 0 );
	for ( int j = 0; j < MAX_TRACEMODEL_VERTS; j++ ) { fprintf( g_golden, "TMVERT %d", j ); V( t.verts[ j ] ); fprintf( g_golden, "\n" ); }
	for ( int j = 0; j <= MAX_TRACEMODEL_EDGES; j++ ) { fprintf( g_golden, "TMEDGE %d %d %d", j, t.edges[ j ].v[ 0 ], t.edges[ j ].v[ 1 ] ); V( t.edges[ j ].normal ); fprintf( g_golden, "\n" ); }
	for ( int j = 0; j < MAX_TRACEMODEL_POLYS; j++ ) {
		fprintf( g_golden, "TMPOLY %d", j ); V( t.polys[ j ].normal ); F( t.polys[ j ].dist ); V( t.polys[ j ].bounds[ 0 ] ); V( t.polys[ j ].bounds[ 1 ] );
		fprintf( g_golden, " %d", t.polys[ j ].numEdges );
		for ( int k = 0; k < MAX_TRACEMODEL_POLYEDGES; k++ ) fprintf( g_golden, " %d", t.polys[ j ].edges[ k ] );
		fprintf( g_golden, "\n" );
	}
}

static void PrintDict( void ) {
	fprintf( g_golden, "DICT %d\n", dict.GetNumKeyVals() );
	for ( int i = 0; i < dict.GetNumKeyVals(); i++ ) {
		fprintf( g_golden, "KV '%s' '%s'\n", dict.GetKeyVal( i )->GetKey().c_str(), dict.GetKeyVal( i )->GetValue().c_str() );
	}
}

static void Run( const idStr &cmd ) {
	if ( cmd == "save" ) {
		delete saveGame; saveGame = NULL;
		delete writeFile;
		writeFile = new idFile_Memory( "savegame" );
		saveGame = new idSaveGame( writeFile );
		return;
	}
	if ( cmd == "int" ) { saveGame->WriteInt( Wi( 1 ) ); return; }
	if ( cmd == "joint" ) { saveGame->WriteJoint( (jointHandle_t) Wi( 1 ) ); return; }
	if ( cmd == "short" ) { saveGame->WriteShort( (short) Wi( 1 ) ); return; }
	if ( cmd == "byte" ) { saveGame->WriteByte( (byte) Wi( 1 ) ); return; }
	if ( cmd == "schar" ) { saveGame->WriteSignedChar( (signed char) Wi( 1 ) ); return; }
	if ( cmd == "float" ) { saveGame->WriteFloat( Wf( 1 ) ); return; }
	if ( cmd == "bool" ) { saveGame->WriteBool( Wi( 1 ) != 0 ); return; }
	if ( cmd == "string" ) { saveGame->WriteString( rest ); return; }
	if ( cmd == "vec2" ) { saveGame->WriteVec2( idVec2( Wf( 1 ), Wf( 2 ) ) ); return; }
	if ( cmd == "vec3" ) { saveGame->WriteVec3( Wv( 1 ) ); return; }
	if ( cmd == "vec4" ) { saveGame->WriteVec4( idVec4( Wf( 1 ), Wf( 2 ), Wf( 3 ), Wf( 4 ) ) ); return; }
	if ( cmd == "vec6" ) { saveGame->WriteVec6( idVec6( Wf( 1 ), Wf( 2 ), Wf( 3 ), Wf( 4 ), Wf( 5 ), Wf( 6 ) ) ); return; }
	if ( cmd == "bounds" ) { saveGame->WriteBounds( idBounds( Wv( 1 ), Wv( 4 ) ) ); return; }
	if ( cmd == "mat3" ) { saveGame->WriteMat3( idMat3( Wv( 1 ), Wv( 4 ), Wv( 7 ) ) ); return; }
	if ( cmd == "angles" ) { saveGame->WriteAngles( idAngles( Wf( 1 ), Wf( 2 ), Wf( 3 ) ) ); return; }
	if ( cmd == "winding" ) {
		idWinding w;
		int n = Wi( 1 );
		w.SetNumPoints( n );
		for ( int i = 0; i < n; i++ ) { w[ i ] = idVec5( Wv( 2 + i * 5 ), idVec2( Wf( 5 + i * 5 ), Wf( 6 + i * 5 ) ) ); }
		saveGame->WriteWinding( w );
		return;
	}
	if ( cmd == "material" ) { saveGame->WriteMaterial( Material( ntok > 1 ? tok[ 1 ] : "" ) ); return; }
	if ( cmd == "usercmd" ) {
		usercmd_t u;
		u.gameFrame = Wi( 1 ); u.gameTime = Wi( 2 ); u.duplicateCount = Wi( 3 ); u.buttons = (byte) Wi( 4 );
		u.forwardmove = (signed char) Wi( 5 ); u.rightmove = (signed char) Wi( 6 ); u.upmove = (signed char) Wi( 7 );
		u.angles[ 0 ] = (short) Wi( 8 ); u.angles[ 1 ] = (short) Wi( 9 ); u.angles[ 2 ] = (short) Wi( 10 );
		u.mx = (short) Wi( 11 ); u.my = (short) Wi( 12 ); u.impulse = (signed char) Wi( 13 ); u.flags = (byte) Wi( 14 ); u.sequence = Wi( 15 );
		saveGame->WriteUsercmd( u );
		return;
	}
	if ( cmd == "trace" ) {
		trace_t t;
		memset( &t, 0, sizeof( t ) );
		t.fraction = Wf( 1 ); t.endpos = Wv( 2 ); t.endAxis = idMat3( Wv( 5 ), Wv( 8 ), Wv( 11 ) );
		t.c.type = (contactType_t) Wi( 14 ); t.c.point = Wv( 15 ); t.c.normal = Wv( 18 ); t.c.dist = Wf( 21 ); t.c.contents = Wi( 22 );
		t.c.material = Material( tok[ 23 ] ); t.c.modelFeature = Wi( 24 ); t.c.trmFeature = Wi( 25 ); t.c.entityNum = Wi( 26 ); t.c.id = Wi( 27 );
		saveGame->WriteTrace( t );
		return;
	}
	if ( cmd == "tracemodel" ) {
		// the arrays of the model are not cleared by its setup: the slots it does not use would be what the stack held (the real
		// WriteTraceModel writes them all), so the harness clears the model first
		idBounds b( Wv( 2 ), Wv( 5 ) );
		idTraceModel t;
		memset( &t, 0, sizeof( t ) );
		if ( idStr::Cmp( tok[ 1 ], "octahedron" ) == 0 ) {
			t.SetupOctahedron( b );
		} else {
			t.SetupBox( b );
		}
		saveGame->WriteTraceModel( t );
		return;
	}
	if ( cmd == "buildnumber" ) { saveGame->WriteBuildNumber( Wi( 1 ) ); return; }
	if ( cmd == "dictset" ) { dict.Set( tok[ 1 ], ntok > 2 ? tok[ 2 ] : "" ); return; }
	if ( cmd == "dictdel" ) { dict.Delete( tok[ 1 ] ); return; }
	if ( cmd == "dictclear" ) { dict.Clear(); return; }
	if ( cmd == "dict" ) { saveGame->WriteDict( &dict ); return; }
	if ( cmd == "nulldict" ) { saveGame->WriteDict( NULL ); return; }
	if ( cmd == "new" ) {
		idTypeInfo *t = idClass::GetClass( tok[ 2 ] );
		idClass *o = t->CreateInstance();
		created.Remove( o );
		objectIds.Append( tok[ 1 ] );
		objects.Append( o );
		return;
	}
	if ( cmd == "seta" ) { idClass *o = Obj( tok[ 1 ] ); if ( o->IsType( hA::Type ) ) static_cast<hA *>( o )->a = Wi( 2 ); else static_cast<idEntity *>( o )->a = Wi( 2 ); return; }
	if ( cmd == "setc" ) { static_cast<hC *>( Obj( tok[ 1 ] ) )->c = Wf( 2 ); return; }
	if ( cmd == "setname" ) { char *p = strchr( rest, ' ' ); static_cast<hC *>( Obj( tok[ 1 ] ) )->name = p ? p + 1 : ""; return; }
	if ( cmd == "link" ) { static_cast<hA *>( Obj( tok[ 1 ] ) )->link = Obj( tok[ 2 ] ); return; }
	if ( cmd == "add" ) { saveGame->AddObject( Obj( tok[ 1 ] ) ); return; }
	if ( cmd == "objectlist" ) { saveGame->WriteObjectList(); return; }
	if ( cmd == "object" ) { saveGame->WriteObject( Obj( tok[ 1 ] ) ); return; }
	if ( cmd == "static" ) { saveGame->WriteStaticObject( *Obj( tok[ 1 ] ) ); return; }
	if ( cmd == "close" ) { saveGame->Close(); return; }
	if ( cmd == "dump" ) {
		int n = writeFile->Length();
		const unsigned char *p = (const unsigned char *) writeFile->GetDataPtr();
		fprintf( g_golden, "BYTES %d\n", n );
		for ( int i = 0; i < n; i += 32 ) {
			fprintf( g_golden, "HEX" );
			for ( int j = i; j < n && j < i + 32; j++ ) fprintf( g_golden, " %02X", p[ j ] );
			fprintf( g_golden, "\n" );
		}
		return;
	}
	if ( cmd == "restore" ) {
		delete restoreGame; restoreGame = NULL;
		delete readFile;
		readFile = new idFile_Memory( "savegame", writeFile->GetDataPtr(), writeFile->Length() );
		restoreGame = new idRestoreGame( readFile );
		created.Clear();
		return;
	}
	if ( cmd == "rint" ) { int v; restoreGame->ReadInt( v ); fprintf( g_golden, "INT %d\n", v ); return; }
	if ( cmd == "rjoint" ) { jointHandle_t v; restoreGame->ReadJoint( v ); fprintf( g_golden, "INT %d\n", (int) v ); return; }
	if ( cmd == "rshort" ) { short v; restoreGame->ReadShort( v ); fprintf( g_golden, "INT %d\n", (int) v ); return; }
	if ( cmd == "rbyte" ) { byte v; restoreGame->ReadByte( v ); fprintf( g_golden, "INT %d\n", (int) v ); return; }
	if ( cmd == "rschar" ) { signed char v; restoreGame->ReadSignedChar( v ); fprintf( g_golden, "INT %d\n", (int) v ); return; }
	if ( cmd == "rfloat" ) { float v; restoreGame->ReadFloat( v ); fprintf( g_golden, "FLOAT" ); F( v ); fprintf( g_golden, "\n" ); return; }
	if ( cmd == "rbool" ) { bool v; restoreGame->ReadBool( v ); fprintf( g_golden, "BOOL %d\n", v ? 1 : 0 ); return; }
	if ( cmd == "rstring" ) { idStr v; restoreGame->ReadString( v ); fprintf( g_golden, "STRING %d '%s'\n", v.Length(), v.c_str() ); return; }
	if ( cmd == "rvec2" ) { idVec2 v; restoreGame->ReadVec2( v ); fprintf( g_golden, "VEC" ); F( v.x ); F( v.y ); fprintf( g_golden, "\n" ); return; }
	if ( cmd == "rvec3" ) { idVec3 v; restoreGame->ReadVec3( v ); fprintf( g_golden, "VEC" ); V( v ); fprintf( g_golden, "\n" ); return; }
	if ( cmd == "rvec4" ) { idVec4 v; restoreGame->ReadVec4( v ); fprintf( g_golden, "VEC" ); for ( int i = 0; i < 4; i++ ) F( v[ i ] ); fprintf( g_golden, "\n" ); return; }
	if ( cmd == "rvec6" ) { idVec6 v; restoreGame->ReadVec6( v ); fprintf( g_golden, "VEC" ); for ( int i = 0; i < 6; i++ ) F( v[ i ] ); fprintf( g_golden, "\n" ); return; }
	if ( cmd == "rbounds" ) { idBounds v; restoreGame->ReadBounds( v ); fprintf( g_golden, "BOUNDS" ); V( v[ 0 ] ); V( v[ 1 ] ); fprintf( g_golden, "\n" ); return; }
	if ( cmd == "rmat3" ) { idMat3 v; restoreGame->ReadMat3( v ); fprintf( g_golden, "MAT3" ); for ( int i = 0; i < 3; i++ ) V( v[ i ] ); fprintf( g_golden, "\n" ); return; }
	if ( cmd == "rangles" ) { idAngles v; restoreGame->ReadAngles( v ); fprintf( g_golden, "ANGLES" ); F( v.pitch ); F( v.yaw ); F( v.roll ); fprintf( g_golden, "\n" ); return; }
	if ( cmd == "rwinding" ) {
		idWinding w; restoreGame->ReadWinding( w );
		fprintf( g_golden, "WINDING %d", w.GetNumPoints() );
		for ( int i = 0; i < w.GetNumPoints(); i++ ) { for ( int j = 0; j < 5; j++ ) F( w[ i ][ j ] ); }
		fprintf( g_golden, "\n" );
		return;
	}
	if ( cmd == "rmaterial" ) { const idMaterial *m; restoreGame->ReadMaterial( m ); fprintf( g_golden, "MATERIAL %s\n", m ? m->GetName() : "NULL" ); return; }
	if ( cmd == "rusercmd" ) {
		usercmd_t u; restoreGame->ReadUsercmd( u );
		fprintf( g_golden, "USERCMD %d %d %d %d %d %d %d %d %d %d %d %d %d %d %d\n", u.gameFrame, u.gameTime, u.duplicateCount, (int) u.buttons,
			(int) u.forwardmove, (int) u.rightmove, (int) u.upmove, (int) u.angles[ 0 ], (int) u.angles[ 1 ], (int) u.angles[ 2 ],
			(int) u.mx, (int) u.my, (int) u.impulse, (int) u.flags, u.sequence );
		return;
	}
	if ( cmd == "rtrace" ) { trace_t t; memset( &t, 0, sizeof( t ) ); restoreGame->ReadTrace( t ); PrintTrace( t ); return; }
	if ( cmd == "rtracemodel" ) { idTraceModel t; restoreGame->ReadTraceModel( t ); PrintTraceModel( t ); return; }
	if ( cmd == "rbuildnumber" ) { restoreGame->ReadBuildNumber(); fprintf( g_golden, "BUILD %d\n", restoreGame->GetBuildNumber() ); return; }
	if ( cmd == "rdict" ) { restoreGame->ReadDict( &dict ); PrintDict(); return; }
	if ( cmd == "createobjects" ) {
		restoreGame->CreateObjects();
		for ( int i = 0; i < created.Num(); i++ ) fprintf( g_golden, "CREATED %d %s\n", i + 1, created[ i ]->GetClassname() );
		return;
	}
	if ( cmd == "restoreobjects" ) { restoreGame->RestoreObjects(); return; }
	if ( cmd == "robject" ) { idClass *o; restoreGame->ReadObject( o ); PrintObjectRef( "OBJECT", o ); return; }
	if ( cmd == "rstatic" ) { restoreGame->ReadStaticObject( *Obj( tok[ 1 ] ) ); return; }
	if ( cmd == "state" ) {
		for ( int i = 0; i < objects.Num(); i++ ) PrintState( objectIds[ i ].c_str(), i + 1, objects[ i ] );
		for ( int i = 0; i < created.Num(); i++ ) PrintState( "restored", i + 1, created[ i ] );
		return;
	}
	if ( cmd == "deleteobjects" ) { restoreGame->DeleteObjects(); created.Clear(); return; }
	if ( cmd == "free" ) { objects.DeleteContents( true ); objectIds.Clear(); return; }
	fprintf( g_golden, "UNKNOWN %s\n", cmd.c_str() );
}

int main( int argc, char **argv ) {
	if ( argc < 3 ) { fprintf( stderr, "usage: harness_savegame <scenario> <golden>\n" ); return 1; }
	Swap_Init();
	idMath::Init();
	idStr::InitMemory();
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
		char *sp = strchr( line, ' ' );
		strcpy( rest, sp ? sp + 1 : "" );
		ntok = 0;
		for ( char *t = strtok( line, " " ); t && ntok < 128; t = strtok( NULL, " " ) ) { strcpy( tok[ ntok++ ], t ); }
		for ( int i = ntok; i < 128; i++ ) tok[ i ][ 0 ] = 0;
		try {
			Run( idStr( tok[0] ) );
		} catch ( int ) {
			// gameLocal.Error: the command is left; the line is already in the golden
		}
	}
	fclose( scn );
	fclose( g_golden );
	return 0;
}
