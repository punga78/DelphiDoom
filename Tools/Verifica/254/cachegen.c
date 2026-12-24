/*
 * Oracle of servercache.dat (issue #254): the real LAN_LoadCachedServers and LAN_SaveServersToCache of
 * client/cl_ui.c of Quake III 1.32 with the real serverInfo_t and netadr_t, cut out by build-servercache.sh.
 * The file system is a buffer in memory. The lists are filled by a rule that the Pascal test repeats.
 */
#include <stdio.h>
#include <string.h>

typedef int qboolean;
typedef unsigned char byte;
typedef int fileHandle_t;

#define MAX_NAME_LENGTH 32
#define MAX_GLOBAL_SERVERS 4096
#define MAX_OTHER_SERVERS 128

#include "cache_netadr.inc"
#include "cache_serverinfo.inc"

static struct {
	int numglobalservers, nummplayerservers, numfavoriteservers, numGlobalServerAddresses;
	serverInfo_t globalServers[MAX_GLOBAL_SERVERS];
	serverInfo_t mplayerServers[MAX_OTHER_SERVERS];
	serverInfo_t favoriteServers[MAX_OTHER_SERVERS];
} cls;

static unsigned char disk[2000000];
static int diskSize, diskRead, diskThere;

static int FS_SV_FOpenFileRead(const char *name, fileHandle_t *file)
{
	(void)name;
	diskRead = 0;
	*file = diskThere;
	return diskThere;
}

static fileHandle_t FS_SV_FOpenFileWrite(const char *name)
{
	(void)name;
	diskSize = 0;
	diskThere = 1;
	return 1;
}

static void FS_Read(void *buffer, int length, fileHandle_t file)
{
	(void)file;
	if (length > diskSize - diskRead)
		length = diskSize - diskRead;
	memcpy(buffer, disk + diskRead, length);
	diskRead += length;
}

static void FS_Write(const void *buffer, int length, fileHandle_t file)
{
	(void)file;
	memcpy(disk + diskSize, buffer, length);
	diskSize += length;
}

static void FS_FCloseFile(fileHandle_t file) { (void)file; }

#include "cache_lan.inc"

static void Fill(serverInfo_t *s, int list, int i)
{
	char name[80];
	s->adr.type = NA_IP;
	s->adr.ip[0] = 10;
	s->adr.ip[1] = (byte)list;
	s->adr.ip[2] = (byte)(i >> 8);
	s->adr.ip[3] = (byte)i;
	{
		int port = 27960 + i;
		((byte *)&s->adr.port)[0] = (byte)(port >> 8);
		((byte *)&s->adr.port)[1] = (byte)port;
	}
	sprintf(name, i == 1 ? "a very long server name that does not fit %d_%d" : "host %d_%d", list, i);
	strncpy(s->hostName, name, MAX_NAME_LENGTH - 1);
	sprintf(name, "q3dm%d", i);
	strncpy(s->mapName, name, MAX_NAME_LENGTH - 1);
	sprintf(name, "mod%d", list);
	strncpy(s->game, name, MAX_NAME_LENGTH - 1);
	s->netType = 1;
	s->gameType = i % 5;
	s->clients = i % 16;
	s->maxClients = 16;
	s->minPing = 3 + i;
	s->maxPing = 500 + i;
	s->ping = i * 7 - 1;
	s->visible = i & 1;
	s->punkbuster = list;
}

static unsigned int Fnv(const unsigned char *data, int size)
{
	unsigned int hash = 2166136261u;
	int i;
	for (i = 0; i < size; i++)
		hash = (hash ^ data[i]) * 16777619u;
	return hash;
}

static void Line(const char *name)
{
	printf("%s: global %d mplayer %d favorites %d additional %d size %d fnv %08x\n", name, cls.numglobalservers,
		cls.nummplayerservers, cls.numfavoriteservers, cls.numGlobalServerAddresses, diskSize,
		Fnv(disk, diskSize));
}

static void SaveLine(const char *name)
{
	LAN_SaveServersToCache();
	Line(name);
}

int main(void)
{
	int i;
	printf("sizeof %d netadr %d\n", (int)sizeof(serverInfo_t), (int)sizeof(netadr_t));
	for (i = 0; i < 3; i++)
		Fill(&cls.globalServers[i], 0, i);
	Fill(&cls.globalServers[200], 0, 200);
	Fill(&cls.mplayerServers[0], 1, 0);
	for (i = 0; i < 2; i++)
		Fill(&cls.favoriteServers[i], 2, i);
	Fill(&cls.favoriteServers[127], 2, 127);
	cls.numglobalservers = 3;
	cls.nummplayerservers = 1;
	cls.numfavoriteservers = 2;
	SaveLine("saved");
	printf("record ");
	for (i = 0; i < (int)sizeof(serverInfo_t); i++)
		printf("%02x", disk[16 + (int)sizeof(serverInfo_t) + i]);
	printf("\n");

	/* into an empty state: the same file again */
	memset(&cls, 0, sizeof(cls));
	cls.numGlobalServerAddresses = 7;
	LAN_LoadCachedServers();
	SaveLine("loaded");

	/* waiting for a master: the count -1 is kept */
	cls.numglobalservers = -1;
	SaveLine("waiting");
	cls.numglobalservers = 3;
	LAN_LoadCachedServers();
	Line("waiting loaded");

	/* a size that is not the one of the lists */
	disk[12] ^= 1;
	cls.numfavoriteservers = 9;
	LAN_LoadCachedServers();
	Line("bad size");

	diskThere = 0;
	cls.numfavoriteservers = 9;
	cls.numGlobalServerAddresses = 9;
	LAN_LoadCachedServers();
	Line("absent");
	return 0;
}
