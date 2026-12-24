{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the OpenGL scene - the old draw list                   }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  The text of gld_drawinfo, gld_AddDrawItem, ADDWALL and of the tails of      }
{  gld_AddFlat and gld_AddSprite of IdTech1\OpenGl\Legacy\gl_render.pas before }
{  IdTech1\GlScene, kept only to compare the new class with it. The global     }
{  variables are fields of a record and Z_Realloc is ReallocMem.               }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.OpenGl.OldSceneDrawList;

// the frame counter is a byte that wraps, as in the engine (compiled without overflow checks)
{$Q-}
{$R-}

interface

type
  // stand-ins of the records of gl_render: only the size and one field to recognise them matter
  GLWall = record
    id: integer;
    filler: array[0..12] of single;
  end;
  PGLWall = ^GLWall;
  GLWallArray = array[0..$FFFF] of GLWall;
  PGLWallArray = ^GLWallArray;

  GLFlat = record
    id: integer;
    filler: array[0..8] of single;
  end;
  PGLFlat = ^GLFlat;
  GLFlatArray = array[0..$FFFF] of GLFlat;
  PGLFlatArray = ^GLFlatArray;

  GLSprite = record
    id: integer;
    filler: array[0..20] of single;
  end;
  PGLSprite = ^GLSprite;
  GLSpriteArray = array[0..$FFFF] of GLSprite;
  PGLSpriteArray = ^GLSpriteArray;

  GLDrawItemType = (
    GLDIT_NONE,
    GLDIT_WALL,
    GLDIT_FLAT,
    GLDIT_SPRITE,
    GLDIT_DLIGHT
  );

  GLDrawItem = record
    itemtype: GLDrawItemType;
    itemcount: integer;
    firstitemindex: integer;
    rendermarker: byte;
  end;
  PGLDrawItem = ^GLDrawItem;
  GLDrawItemArray = array[0..$FFFF] of GLDrawItem;
  PGLDrawItemArray = ^GLDrawItemArray;

  GLDrawInfo = record
    walls: PGLWallArray;
    num_walls: integer;
    max_walls: integer;
    flats: PGLFlatArray;
    num_flats: integer;
    max_flats: integer;
    sprites: PGLSpriteArray;
    num_sprites: integer;
    max_sprites: integer;
    drawitems: PGLDrawItemArray;
    num_drawitems: integer;
    max_drawitems: integer;
  end;

  TOldSceneDrawList = record
    gld_drawinfo: GLDrawInfo;
    rendermarker: byte;
  end;

procedure old_InitDrawList(var AOld: TOldSceneDrawList);

// the lines of gld_StartDrawScene that start a frame
procedure old_StartFrame(var AOld: TOldSceneDrawList);

procedure old_AddWall(var AOld: TOldSceneDrawList; AWall: PGLWall);

procedure old_AddFlat(var AOld: TOldSceneDrawList; const AFlat: GLFlat);

procedure old_AddSprite(var AOld: TOldSceneDrawList; const ASprite: GLSprite);

// the zone gave the blocks back at the end of the level and gld_PreprocessLevel cleared the record
procedure old_NewLevel(var AOld: TOldSceneDrawList);

implementation

procedure old_InitDrawList(var AOld: TOldSceneDrawList);
begin
  FillChar(AOld, SizeOf(AOld), 0);
end;

procedure old_StartFrame(var AOld: TOldSceneDrawList);
begin
  with AOld do
  begin
    inc(rendermarker);
    gld_drawinfo.num_walls := 0;
    gld_drawinfo.num_flats := 0;
    gld_drawinfo.num_sprites := 0;
    gld_drawinfo.num_drawitems := 0;
  end;
end;

procedure gld_AddDrawItem(var AOld: TOldSceneDrawList; AItemType: GLDrawItemType; AItemIndex: integer);
var
  LItem: PGLDrawItem;
begin
  with AOld do
  begin
    if gld_drawinfo.num_drawitems >= gld_drawinfo.max_drawitems then
    begin
      gld_drawinfo.max_drawitems := gld_drawinfo.max_drawitems + 64;
      ReallocMem(gld_drawinfo.drawitems, gld_drawinfo.max_drawitems * SizeOf(GLDrawItem));
      LItem := @gld_drawinfo.drawitems[gld_drawinfo.num_drawitems];
      LItem.itemtype := AItemType;
      LItem.itemcount := 1;
      LItem.firstitemindex := AItemIndex;
      LItem.rendermarker := rendermarker;
      exit;
    end;
    LItem := @gld_drawinfo.drawitems[gld_drawinfo.num_drawitems];
    if LItem.rendermarker <> rendermarker then
    begin
      LItem.itemtype := GLDIT_NONE;
      LItem.rendermarker := rendermarker;
    end;
    if LItem.itemtype <> AItemType then
    begin
      if LItem.itemtype <> GLDIT_NONE then
      begin
        inc(gld_drawinfo.num_drawitems);
      end;
      if gld_drawinfo.num_drawitems >= gld_drawinfo.max_drawitems then
      begin
        gld_drawinfo.max_drawitems := gld_drawinfo.max_drawitems + 64;
        ReallocMem(gld_drawinfo.drawitems, gld_drawinfo.max_drawitems * SizeOf(GLDrawItem));
      end;
      LItem := @gld_drawinfo.drawitems[gld_drawinfo.num_drawitems];
      LItem.itemtype := AItemType;
      LItem.itemcount := 1;
      LItem.firstitemindex := AItemIndex;
      LItem.rendermarker := rendermarker;
      exit;
    end;
    inc(LItem.itemcount);
  end;
end;

procedure old_AddWall(var AOld: TOldSceneDrawList; AWall: PGLWall);
begin
  with AOld do
  begin
    if gld_drawinfo.num_walls >= gld_drawinfo.max_walls then
    begin
      gld_drawinfo.max_walls := gld_drawinfo.max_walls + 128;
      ReallocMem(gld_drawinfo.walls, gld_drawinfo.max_walls * SizeOf(GLWall));
    end;
    gld_AddDrawItem(AOld, GLDIT_WALL, gld_drawinfo.num_walls);
    gld_drawinfo.walls[gld_drawinfo.num_walls] := AWall^;
    inc(gld_drawinfo.num_walls);
  end;
end;

procedure old_AddFlat(var AOld: TOldSceneDrawList; const AFlat: GLFlat);
begin
  with AOld do
  begin
    if gld_drawinfo.num_flats >= gld_drawinfo.max_flats then
    begin
      gld_drawinfo.max_flats := gld_drawinfo.max_flats + 128;
      ReallocMem(gld_drawinfo.flats, gld_drawinfo.max_flats * SizeOf(GLFlat));
    end;
    gld_AddDrawItem(AOld, GLDIT_FLAT, gld_drawinfo.num_flats);
    gld_drawinfo.flats[gld_drawinfo.num_flats] := AFlat;
    inc(gld_drawinfo.num_flats);
  end;
end;

procedure old_AddSprite(var AOld: TOldSceneDrawList; const ASprite: GLSprite);
begin
  with AOld do
  begin
    if gld_drawinfo.num_sprites >= gld_drawinfo.max_sprites then
    begin
      gld_drawinfo.max_sprites := gld_drawinfo.max_sprites + 128;
      ReallocMem(gld_drawinfo.sprites, gld_drawinfo.max_sprites * SizeOf(GLSprite));
    end;
    gld_AddDrawItem(AOld, GLDIT_SPRITE, gld_drawinfo.num_sprites);
    gld_drawinfo.sprites[gld_drawinfo.num_sprites] := ASprite;
    inc(gld_drawinfo.num_sprites);
  end;
end;

procedure old_NewLevel(var AOld: TOldSceneDrawList);
begin
  with AOld do
  begin
    FreeMem(gld_drawinfo.walls);
    FreeMem(gld_drawinfo.flats);
    FreeMem(gld_drawinfo.sprites);
    FreeMem(gld_drawinfo.drawitems);
    FillChar(gld_drawinfo, SizeOf(GLDrawInfo), 0);
  end;
end;

end.
