// Issue #251 (pure mode restart): driver of the parity harness. Written for this repository. The body of
// ApplyRestart is the REAL block of idFileSystemLocal::Startup that orders the search list after a restart in pure
// mode, cut out of framework\FileSystem.cpp by Build-Harness-Restart.ps1 into restart_extract.inc; around it there
// are only the names it uses.
//
// Usage: harness.exe <cases.txt> <golden.txt>
//
// CASES: "name|search list|restart checksums|game pak checksum"; a D of the search list is a folder, a number is a pak
// with that checksum. GOLDEN: "name order <positions of the search list in the new order> | server <checksums> |
// gamepak <n>", or "name fatal".
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <stdarg.h>
#include <string>
#include <vector>

struct pack_t { unsigned int checksum; };
struct searchpath_t { pack_t *pack; searchpath_t *next; int position; };
template<class T> struct idList {
	std::vector<T> items;
	int Num() const { return (int)items.size(); }
	T &operator[]( int i ) { return items[i]; }
	int FindIndex( const T &v ) const { for ( size_t i = 0; i < items.size(); i++ ) if ( items[i] == v ) return (int)i; return -1; }
	void RemoveIndex( int i ) { items.erase( items.begin() + i ); }
	void Append( const T &v ) { items.push_back( v ); }
};
struct idStr { std::string s; void Clear() { s.clear(); } void operator+=( const char *t ) { s += t; } const char *c_str() const { return s.c_str(); } };
static const char *va( const char *, ... ) { return ""; }
struct Fatal {};
struct FakeCommon { void Printf( const char *, ... ) {} void FatalError( const char *, ... ) { throw Fatal(); } };
static FakeCommon fakeCommon, *common = &fakeCommon;
struct FakeCVar { bool GetBool() const { return true; } };
static FakeCVar fs_debug;

struct Fs {
	searchpath_t *searchPaths;
	idList<pack_t *> serverPaks;
	idList<int> restartChecksums;
	int restartGamePakChecksum;
	int gamePakChecksum;
	void ApplyRestart() {
		int i;
		searchpath_t **search;
#include "restart_extract.inc"
	}
};

int main( int argc, char **argv ) {
	FILE *cases = fopen( argv[1], "rb" );
	FILE *golden = fopen( argv[2], "wb" );
	if ( !cases || !golden ) return 2;
	static char line[4096];
	while ( fgets( line, sizeof( line ), cases ) ) {
		line[strcspn( line, "\r\n" )] = 0;
		if ( !line[0] || line[0] == '#' ) continue;
		std::vector<std::string> fields;
		std::string text = line;
		size_t from = 0, at;
		while ( ( at = text.find( '|', from ) ) != std::string::npos ) { fields.push_back( text.substr( from, at - from ) ); from = at + 1; }
		fields.push_back( text.substr( from ) );
		Fs fs;
		fs.searchPaths = 0;
		fs.gamePakChecksum = 0;
		fs.restartGamePakChecksum = atoi( fields[3].c_str() );
		searchpath_t **tail = &fs.searchPaths;
		int position = 0;
		std::string list = fields[1];
		for ( char *word = strtok( &list[0], " " ); word; word = strtok( 0, " " ) ) {
			searchpath_t *entry = new searchpath_t();
			entry->next = 0;
			entry->position = position++;
			entry->pack = 0;
			if ( word[0] != 'D' ) { entry->pack = new pack_t; entry->pack->checksum = atoi( word ); }
			*tail = entry;
			tail = &entry->next;
		}
		std::string wanted = fields[2];
		for ( char *word = strtok( &wanted[0], " " ); word; word = strtok( 0, " " ) ) fs.restartChecksums.Append( atoi( word ) );
		try {
			fs.ApplyRestart();
		} catch ( Fatal & ) {
			fprintf( golden, "%s fatal\n", fields[0].c_str() );
			continue;
		}
		fprintf( golden, "%s order", fields[0].c_str() );
		for ( searchpath_t *entry = fs.searchPaths; entry; entry = entry->next ) fprintf( golden, " %d", entry->position );
		fprintf( golden, " | server" );
		for ( int i = 0; i < fs.serverPaks.Num(); i++ ) fprintf( golden, " %u", fs.serverPaks[i]->checksum );
		fprintf( golden, " | gamepak %d\n", fs.gamePakChecksum );
	}
	fclose( cases );
	fclose( golden );
	return 0;
}
