// Issue #255 (Doom 3, phase 8, ARB2 backend, slice 4): driver of the parity harness of the ARB programs of the backend.
// Written for this repository (GPL v2 or later). Build-Harness-Programs.ps1 cuts the REAL code out of Reference\doom3\neo at
// build time and puts it where the @@...@@ markers are (nothing of Doom 3 is stored in the repository):
//   tr_local.h     program_t
//   draw_arb2.cpp  progDef_t, MAX_GLPROGS, progs[], R_LoadARBProgram, R_FindARBProgram, R_ReloadARBPrograms_f, R_ARB2_Init
//   idlib\Str.cpp  idStr::StripFileExtension, idStr::Icmp (as members of the small idStr of this driver)
// No idlib: the qgl* functions are stubs that write the line that TGlCallEncoder writes for the same call (the text of
// glProgramStringARB as h:<FNV-1a>/<length>); glGetError, glGetIntegerv and glGetString answer from the queues of the
// scenario, else as TD3GlDriverAnswers (no error, position -1, empty text). fileSystem reads <folder>/<path> from the disk.
//
// Usage: harness_programs.exe <scenario.scn> <golden.txt> [<folder>]   (the folder overrides the folder of the scenario)
//
// SCENARIO ('#' lines and empty lines are skipped; numbers in decimal or 0x hexadecimal):
//   folder <path>            the folder that has glprogs/ (relative to the scenario file)
//   config key=value ...     glConfig: initialized (isInitialized), vp (ARBVertexProgramAvailable), fp (...Fragment...)
//   answer error <n>         queues the answer of the next glGetError
//   answer position <n>      queues the answer of the next glGetIntegerv( GL_PROGRAM_ERROR_POSITION_ARB )
//   answer string <text>     queues the answer of the next glGetString( GL_PROGRAM_ERROR_STRING_ARB ) (the rest of the line)
//   init                     R_ARB2_Init, then ALLOW <0|1>
//   reload                   R_ReloadARBPrograms_f
//   find vp|fp <name>        R_FindARBProgram, then IDENT <n>
//   load <index>             R_LoadARBProgram
//   dump                     PROG <index> $<target> <ident> <name> for every program of the table
//   stat <name>              STAT <name> bytes=<n> lines=<n> instructions=<n> of glprogs/<name> as the file system gives it
//                            (lines: line feeds plus a last line without one; instructions: semicolons). A cross check of
//                            the two readers, not code of the original
// GOLDEN: for every command "> " and the command as written, then the GL calls it made, PRINTF <line> for every complete line
// of common->Printf (the console keeps the pieces until a line feed; a carriage return of the text is written as \r), and
// ERROR <text> for common->Error (the Error throws: the rest of the call is not run). What is pending at the end is a last
// PRINTF line.

#include <windows.h>
#include <gl/gl.h>
#include "glext.h"
#include <stdio.h>
#include <stdlib.h>
#include <stdarg.h>
#include <string.h>
#include <malloc.h>
#include <string>
#include <deque>
#include <map>

typedef unsigned char byte;

static FILE *out = NULL;
static std::string folder;

static void Line( const char *fmt, ... ) {
	va_list args;
	va_start( args, fmt );
	vfprintf( out, fmt, args );
	va_end( args );
	fputc( '\n', out );
}

// ---------------------------------------------------------------------------------------------------------------------------
// the encoder of the recorder (TGlFnv and TGlCallEncoder.FormatBlock)

static const unsigned long long FNV_OFFSET = 0xCBF29CE484222325ULL;
static const unsigned long long FNV_PRIME = 0x00000100000001B3ULL;

static unsigned long long Fnv( unsigned long long hash, const void *data, size_t size ) {
	const byte *p = (const byte *)data;
	for ( size_t i = 0; i < size; i++ ) {
		hash = ( hash ^ p[i] ) * FNV_PRIME;
	}
	return hash;
}

static std::string Block( const void *data, long long size ) {
	char text[64];
	if ( data == NULL ) {
		return "nil";
	}
	if ( size <= 0 || size > 268435456 ) {
		return "ptr";
	}
	sprintf( text, "h:%016llx/%lld", Fnv( FNV_OFFSET, data, (size_t)size ), size );
	return text;
}

// ---------------------------------------------------------------------------------------------------------------------------
// the answers of the driver (TD3GlDriverAnswers)

static std::deque<unsigned> errorAnswers;
static std::deque<int> positionAnswers;
static std::deque<std::string> stringAnswers;
static std::string lastString;

static void qglBindProgramARB( GLenum target, GLuint program ) { Line( "glBindProgramARB($%04X,%u)", target, program ); }
static GLenum qglGetError( void ) {
	Line( "glGetError()" );
	if ( errorAnswers.empty() ) {
		return GL_NO_ERROR;
	}
	unsigned error = errorAnswers.front();
	errorAnswers.pop_front();
	return error;
}
static void qglProgramStringARB( GLenum target, GLenum format, GLsizei len, const void *string ) {
	Line( "glProgramStringARB($%04X,$%04X,%d,%s)", target, format, len, Block( string, len ).c_str() );
}
static void qglGetIntegerv( GLenum pname, GLint *params ) {
	Line( "glGetIntegerv($%04X,%s)", pname, params != NULL ? "ptr" : "nil" );
	if ( pname == GL_PROGRAM_ERROR_POSITION_ARB ) {
		if ( positionAnswers.empty() ) {
			*params = -1;
		} else {
			*params = positionAnswers.front();
			positionAnswers.pop_front();
		}
	} else {
		*params = 0;
	}
}
static const GLubyte *qglGetString( GLenum name ) {
	Line( "glGetString($%04X)", name );
	lastString = "";
	if ( name == GL_PROGRAM_ERROR_STRING_ARB && !stringAnswers.empty() ) {
		lastString = stringAnswers.front();
		stringAnswers.pop_front();
	}
	return (const GLubyte *)lastString.c_str();
}

// ---------------------------------------------------------------------------------------------------------------------------
// the engine around the cut code

struct harnessError_t { int dummy; };

static std::string pending;

static void PrintLine( const std::string &text ) {
	std::string escaped;
	for ( size_t i = 0; i < text.size(); i++ ) {
		if ( text[i] == '\r' ) {
			escaped += "\\r";
		} else {
			escaped += text[i];
		}
	}
	Line( "PRINTF %s", escaped.c_str() );
}

static void FlushPending( void ) {
	if ( !pending.empty() ) {
		PrintLine( pending );
		pending.clear();
	}
}

struct fakeCommon_t {
	void Printf( const char *fmt, ... ) {
		// the text can be a whole program (error at %i:\n%s): no fixed buffer
		va_list args;
		va_start( args, fmt );
		int length = vsnprintf( NULL, 0, fmt, args );
		va_end( args );
		std::string text( length + 1, '\0' );
		va_start( args, fmt );
		vsnprintf( &text[0], length + 1, fmt, args );
		va_end( args );
		text.resize( length );
		pending += text;
		size_t at;
		while ( ( at = pending.find( '\n' ) ) != std::string::npos ) {
			PrintLine( pending.substr( 0, at ) );
			pending.erase( 0, at + 1 );
		}
	}
	void Error( const char *fmt, ... ) {
		char text[1024];
		va_list args;
		va_start( args, fmt );
		vsnprintf( text, sizeof( text ), fmt, args );
		va_end( args );
		Line( "ERROR %s", text );
		harnessError_t error = { 0 };
		throw error;
	}
};
static fakeCommon_t commonObject;
static fakeCommon_t *common = &commonObject;

// the small idStr of the cut code: the two members come from idlib\Str.cpp
#define INTSIGNBITNOTSET( i ) ( ( ~( (const unsigned long)( i ) ) ) >> 31 )
class idStr {
public:
	idStr( const char *text ) { len = (int)strlen( text ); data = (char *)malloc( len + 1 ); strcpy( data, text ); }
	~idStr() { free( data ); }
	void operator+=( const char *text ) {
		int added = (int)strlen( text );
		data = (char *)realloc( data, len + added + 1 );
		strcpy( data + len, text );
		len += added;
	}
	const char *c_str( void ) const { return data; }
	idStr &StripFileExtension( void );
	static int Icmp( const char *s1, const char *s2 );
private:
	char *data;
	int len;
};

@@STR_FUNCTIONS@@

class idCmdArgs {
public:
	idCmdArgs( void ) {}
};

struct fakeFileSystem_t {
	int ReadFile( const char *relativePath, void **buffer, void *timestamp ) {
		std::string path = folder + "\\" + relativePath;
		for ( size_t i = 0; i < path.size(); i++ ) {
			if ( path[i] == '/' ) path[i] = '\\';
		}
		*buffer = NULL;
		FILE *f = fopen( path.c_str(), "rb" );
		if ( f == NULL ) {
			return -1;
		}
		fseek( f, 0, SEEK_END );
		long length = ftell( f );
		fseek( f, 0, SEEK_SET );
		char *data = (char *)malloc( length + 1 );
		fread( data, 1, length, f );
		fclose( f );
		// idFileSystemLocal::ReadFile ends the buffer with a 0
		data[length] = 0;
		*buffer = data;
		return (int)length;
	}
	void FreeFile( void *buffer ) { free( buffer ); }
};
static fakeFileSystem_t fileSystemObject;
static fakeFileSystem_t *fileSystem = &fileSystemObject;

struct fakeGlConfig_t {
	bool isInitialized;
	bool ARBVertexProgramAvailable, ARBFragmentProgramAvailable;
	bool allowARB2Path;
};
static fakeGlConfig_t glConfig = { true, true, true, false };

@@PROGRAM_T@@

@@DRAW_ARB2@@

// ---------------------------------------------------------------------------------------------------------------------------
// the scenario

static const char *Value( const char *text, const char *key ) {
	size_t keyLength = strlen( key );
	const char *p = text;
	while ( ( p = strstr( p, key ) ) != NULL ) {
		if ( ( p == text || p[-1] == ' ' ) && p[keyLength] == '=' ) {
			return p + keyLength + 1;
		}
		p += keyLength;
	}
	return NULL;
}

static int Number( const char *text ) {
	return (int)strtol( text, NULL, 0 );
}

static void Configure( const char *arguments ) {
	const char *v;
	if ( ( v = Value( arguments, "initialized" ) ) != NULL ) glConfig.isInitialized = Number( v ) != 0;
	if ( ( v = Value( arguments, "vp" ) ) != NULL ) glConfig.ARBVertexProgramAvailable = Number( v ) != 0;
	if ( ( v = Value( arguments, "fp" ) ) != NULL ) glConfig.ARBFragmentProgramAvailable = Number( v ) != 0;
}

static char *Split( char *text ) {
	char *rest = strchr( text, ' ' );
	if ( rest == NULL ) {
		return text + strlen( text );
	}
	*rest++ = 0;
	while ( *rest == ' ' ) rest++;
	return rest;
}

static void Stat( const char *name ) {
	std::string path = std::string( "glprogs/" ) + name;
	void *buffer;
	int length = fileSystem->ReadFile( path.c_str(), &buffer, NULL );
	if ( buffer == NULL ) {
		Line( "STAT %s missing", name );
		return;
	}
	const char *text = (const char *)buffer;
	int lines = 0, instructions = 0;
	for ( int i = 0; i < length; i++ ) {
		if ( text[i] == '\n' ) lines++;
		if ( text[i] == ';' ) instructions++;
	}
	if ( length > 0 && text[length - 1] != '\n' ) lines++;
	Line( "STAT %s bytes=%d lines=%d instructions=%d", name, length, lines, instructions );
	fileSystem->FreeFile( buffer );
}

static void Run( char *line, const std::string &scenarioFolder, bool folderGiven ) {
	char *arguments = Split( line );
	if ( !strcmp( line, "folder" ) ) {
		if ( !folderGiven ) {
			folder = scenarioFolder + "\\" + arguments;
		}
	} else if ( !strcmp( line, "config" ) ) {
		Configure( arguments );
	} else if ( !strcmp( line, "answer" ) ) {
		char *value = Split( arguments );
		if ( !strcmp( arguments, "error" ) ) {
			errorAnswers.push_back( (unsigned)strtoul( value, NULL, 0 ) );
		} else if ( !strcmp( arguments, "position" ) ) {
			positionAnswers.push_back( Number( value ) );
		} else if ( !strcmp( arguments, "string" ) ) {
			stringAnswers.push_back( value );
		} else {
			fprintf( stderr, "unknown answer: %s\n", arguments );
			exit( 3 );
		}
	} else if ( !strcmp( line, "init" ) ) {
		R_ARB2_Init();
		Line( "ALLOW %d", glConfig.allowARB2Path ? 1 : 0 );
	} else if ( !strcmp( line, "reload" ) ) {
		R_ReloadARBPrograms_f( idCmdArgs() );
	} else if ( !strcmp( line, "find" ) ) {
		char *name = Split( arguments );
		GLenum target = !strcmp( arguments, "vp" ) ? GL_VERTEX_PROGRAM_ARB : GL_FRAGMENT_PROGRAM_ARB;
		int ident = R_FindARBProgram( target, name );
		Line( "IDENT %d", ident );
	} else if ( !strcmp( line, "load" ) ) {
		R_LoadARBProgram( Number( arguments ) );
	} else if ( !strcmp( line, "dump" ) ) {
		for ( int i = 0; i < MAX_GLPROGS && progs[i].name[0]; i++ ) {
			Line( "PROG %d $%04X %u %s", i, progs[i].target, progs[i].ident, progs[i].name );
		}
	} else if ( !strcmp( line, "stat" ) ) {
		Stat( arguments );
	} else {
		fprintf( stderr, "unknown command: %s\n", line );
		exit( 3 );
	}
}

int main( int argc, char **argv ) {
	if ( argc != 3 && argc != 4 ) {
		fprintf( stderr, "usage: harness_programs <scenario.scn> <golden.txt> [<folder>]\n" );
		return 2;
	}
	FILE *in = fopen( argv[1], "rt" );
	if ( in == NULL ) {
		fprintf( stderr, "cannot read %s\n", argv[1] );
		return 2;
	}
	std::string scenarioFolder = argv[1];
	size_t slash = scenarioFolder.find_last_of( "\\/" );
	scenarioFolder = slash == std::string::npos ? std::string( "." ) : scenarioFolder.substr( 0, slash );
	bool folderGiven = argc == 4;
	folder = folderGiven ? argv[3] : scenarioFolder;
	// text mode: CRLF line ends, as the other data files of the repository
	out = fopen( argv[2], "wt" );
	if ( out == NULL ) {
		fprintf( stderr, "cannot write %s\n", argv[2] );
		return 2;
	}
	char line[4096];
	while ( fgets( line, sizeof( line ), in ) != NULL ) {
		size_t length = strlen( line );
		while ( length > 0 && ( line[length - 1] == '\n' || line[length - 1] == '\r' || line[length - 1] == ' ' ) ) {
			line[--length] = 0;
		}
		char *start = line;
		while ( *start == ' ' || *start == '\t' ) start++;
		if ( *start == 0 || *start == '#' ) {
			continue;
		}
		Line( "> %s", start );
		try {
			Run( start, scenarioFolder, folderGiven );
		} catch ( harnessError_t & ) {
			// common->Error: the call stops here, the next command goes on
		}
	}
	FlushPending();
	fclose( in );
	fclose( out );
	return 0;
}
