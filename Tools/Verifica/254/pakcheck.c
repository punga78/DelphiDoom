/*
  Oracle of the pure paks of Quake III (issue #254): the real Com_BlockChecksum and Com_BlockChecksumKey of md4.c and the
  real FS_PathCmp, FS_FilenameCompare, FS_LoadedPakChecksums, FS_LoadedPakPureChecksums, FS_ReferencedPakChecksums and
  FS_ReferencedPakPureChecksums of files.c (cut by line ranges in build-pakcheck.sh into pakcheck_real.inc), with a
  reader of the central directory of a ZIP that does what LoadZipFile does: the CRC-32 of the entries whose size is
  not 0, in the order of the file (fs_headerLongs).
  Usage: pakcheck <game folder> <feed> [<feed> ...]
    pak <name> checksum <%i>                      in search order (the last of the sorted list comes first)
    loaded <FS_LoadedPakChecksums>
    pure <feed> <name> <%i>  and  loadedpure <feed> <FS_LoadedPakPureChecksums>
    first <file> <name>                           the pak of the search list that holds the file (FS_FileIsInPAK)
    scenario <feed> <text>: FS_ReferencedPakChecksums and FS_ReferencedPakPureChecksums when the paks named are marked
    (cgame, ui and general references: the first pak that holds vm/cgame.qvm, vm/ui.qvm and the paks that hold the
    files of textures/ and sound/ of a fixed list); with the fake checksum 0 and 12345
*/
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <stdarg.h>
#include <ctype.h>
#include <dirent.h>

#define qboolean int
#define qtrue 1
#define qfalse 0
#define BIG_INFO_STRING 8192
#define MAX_QPATH 64
#define FS_GENERAL_REF 0x01
#define FS_UI_REF 0x02
#define FS_CGAME_REF 0x04
#define FS_QAGAME_REF 0x08
#define BASEGAME "baseoa"
#define QDECL
#define ERR_FATAL 0
#define LittleLong(x) (x)
static void Com_Error(int level, const char *fmt, ...) { fprintf(stderr, "Com_Error: %s\n", fmt); exit(2); }

#define __VECTORC
#include "md4.c"

typedef struct {
  char pakFilename[260];
  char pakBasename[MAX_QPATH];
  char pakGamename[MAX_QPATH];
  int checksum;
  int pure_checksum;
  int referenced;
  int numHeader;
  int numEntries;
  char **names;
  unsigned *crcs;
} pack_t;
typedef struct searchpath_s {
  struct searchpath_s *next;
  pack_t *pack;
} searchpath_t;
static searchpath_t *fs_searchpaths;
static int fs_checksumFeed;
static int fs_fakeChkSum;

#include "pakcheck_real.inc"

static unsigned short U16(const unsigned char *p) { return p[0] | (p[1] << 8); }
static unsigned U32(const unsigned char *p) { return p[0] | (p[1] << 8) | (p[2] << 16) | ((unsigned)p[3] << 24); }

static pack_t *LoadPack(const char *folder, const char *name) {
  char path[600];
  FILE *f;
  unsigned char *buf;
  long size, pos;
  int count, i, headerCount = 0;
  unsigned cdOffset;
  pack_t *pack;
  unsigned *headerLongs;
  snprintf(path, sizeof(path), "%s/%s", folder, name);
  f = fopen(path, "rb");
  if (!f) return NULL;
  fseek(f, 0, SEEK_END);
  size = ftell(f);
  fseek(f, 0, SEEK_SET);
  buf = malloc(size);
  if (fread(buf, 1, size, f) != (size_t)size) return NULL;
  fclose(f);
  for (pos = size - 22; pos >= 0; pos--)
    if (U32(buf + pos) == 0x06054b50) break;
  if (pos < 0) return NULL;
  count = U16(buf + pos + 10);
  cdOffset = U32(buf + pos + 16);
  pack = calloc(1, sizeof(pack_t));
  headerLongs = malloc(4 * count);
  pack->names = calloc(count, sizeof(char *));
  pack->numEntries = count;
  pos = cdOffset;
  for (i = 0; i < count; i++) {
    int nameLen = U16(buf + pos + 28), extraLen = U16(buf + pos + 30), commentLen = U16(buf + pos + 32);
    unsigned crc = U32(buf + pos + 16), uncompressed = U32(buf + pos + 24);
    char *n = malloc(nameLen + 1);
    int k;
    memcpy(n, buf + pos + 46, nameLen);
    n[nameLen] = 0;
    for (k = 0; n[k]; k++) n[k] = tolower((unsigned char)n[k]);
    pack->names[i] = n;
    if (uncompressed > 0) headerLongs[headerCount++] = crc;
    pos += 46 + nameLen + extraLen + commentLen;
  }
  pack->crcs = headerLongs;
  pack->numHeader = headerCount;
  pack->checksum = Com_BlockChecksum(headerLongs, 4 * headerCount);
  snprintf(pack->pakFilename, sizeof(pack->pakFilename), "%s", path);
  snprintf(pack->pakBasename, sizeof(pack->pakBasename), "%s", name);
  if (strlen(pack->pakBasename) > 4) pack->pakBasename[strlen(pack->pakBasename) - 4] = 0;
  free(buf);
  return pack;
}

static void SetFeed(int feed) {
  searchpath_t *s;
  fs_checksumFeed = feed;
  for (s = fs_searchpaths; s; s = s->next)
    s->pack->pure_checksum = Com_BlockChecksumKey(s->pack->crcs, 4 * s->pack->numHeader, LittleLong(feed));
}

static pack_t *FirstPackWith(const char *file) {
  searchpath_t *s;
  int n;
  for (s = fs_searchpaths; s; s = s->next)
    for (n = 0; n < s->pack->numEntries; n++)
      if (!FS_FilenameCompare(s->pack->names[n], file)) return s->pack;
  return NULL;
}

static int cmpnames(const void *a, const void *b) { return FS_PathCmp(*(char **)a, *(char **)b); }

int main(int argc, char **argv) {
  const char *folder = argv[1];
  char *names[256];
  int count = 0, i, f;
  DIR *d = opendir(folder);
  struct dirent *e;
  searchpath_t *s;
  if (!d) return 1;
  while ((e = readdir(d))) {
    size_t l = strlen(e->d_name);
    if (l > 4 && !strcasecmp(e->d_name + l - 4, ".pk3")) names[count++] = strdup(e->d_name);
  }
  closedir(d);
  qsort(names, count, sizeof(char *), cmpnames);
  for (i = 0; i < count; i++) {
    pack_t *pack = LoadPack(folder, names[i]);
    searchpath_t *sp;
    if (!pack) continue;
    strcpy(pack->pakGamename, strrchr(folder, '/') ? strrchr(folder, '/') + 1 : folder);
    sp = calloc(1, sizeof(searchpath_t));
    sp->pack = pack;
    sp->next = fs_searchpaths;
    fs_searchpaths = sp;
  }
  for (s = fs_searchpaths; s; s = s->next) printf("pak %s checksum %i\n", s->pack->pakBasename, s->pack->checksum);
  printf("loaded %s\n", FS_LoadedPakChecksums());
  for (f = 2; f < argc; f++) {
    int feed = atoi(argv[f]);
    SetFeed(feed);
    for (s = fs_searchpaths; s; s = s->next) printf("pure %i %s %i\n", feed, s->pack->pakBasename, s->pack->pure_checksum);
    printf("loadedpure %i %s\n", feed, FS_LoadedPakPureChecksums());
  }
  {
    const char *files[] = {"vm/cgame.qvm", "vm/ui.qvm", "vm/qagame.qvm", "default.cfg", NULL};
    int k;
    for (k = 0; files[k]; k++) {
      pack_t *pack = FirstPackWith(files[k]);
      if (pack) printf("first %s %s\n", files[k], pack->pakBasename);
    }
  }
  /* the references of a client that loaded the cgame, the ui and read a texture and a sound */
  {
    const char *general[] = {"textures/sfx/beam.tga", "sound/player/footsteps/step1.wav", "models/weapons2/rocketl/rocketl.md3", NULL};
    int k, fake;
    for (f = 2; f < argc; f++) {
      int feed = atoi(argv[f]);
      for (fake = 0; fake < 2; fake++) {
        pack_t *pack;
        for (s = fs_searchpaths; s; s = s->next) s->pack->referenced = 0;
        SetFeed(feed);
        fs_fakeChkSum = fake ? 12345 : 0;
        if ((pack = FirstPackWith("vm/cgame.qvm"))) pack->referenced |= FS_CGAME_REF | FS_GENERAL_REF;
        if ((pack = FirstPackWith("vm/ui.qvm"))) pack->referenced |= FS_UI_REF | FS_GENERAL_REF;
        for (k = 0; general[k]; k++)
          if ((pack = FirstPackWith(general[k]))) pack->referenced |= FS_GENERAL_REF;
        printf("referenced %i fake %i %s\n", feed, fake, FS_ReferencedPakChecksums());
        printf("referencedpure %i fake %i %s\n", feed, fake, FS_ReferencedPakPureChecksums());
      }
    }
  }
  return 0;
}
