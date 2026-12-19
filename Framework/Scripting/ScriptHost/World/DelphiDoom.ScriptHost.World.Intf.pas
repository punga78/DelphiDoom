{******************************************************************************}
{                                                                              }
{  DelphiDoom: script host - what the vertex, side and line functions of the   }
{  scripts ask of the engine                                                   }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{  IScriptWorld is the only door to vertexes[], sides[] and lines[]: the       }
{  classes of the library check the indexes and build the values that scripts  }
{  see (handles, invalid numbers), the engine answers with the raw data.       }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.ScriptHost.World.Intf;

interface

uses
  DelphiDoom.ScriptHost.Intf,
  DelphiDoom.ScriptHost.ScriptFunctionSection.Intf;

const
  /// <summary>What a function of the scripts gives for a vertex, side, line or sector that is not there (the old MAXKEY)</summary>
  SCRIPT_INVALID_ID = 2147483647;
  /// <summary>What IScriptWorld gives for a sector that a line or a side does not have</summary>
  SCRIPT_WORLD_NO_SECTOR = -1;

type
  /// <summary>
  ///   The offsets of a side that scripts can read and write. sofMidRow is a name of the scripts
  ///   only: the library turns it into sofBottomRow (a defect of the old code, kept), so the
  ///   world never gets it
  /// </summary>
  TScriptSideOffset = (
    sofTexture, sofTopTexture, sofBottomTexture, sofMiddleTexture, sofRow, sofTopRow, sofBottomRow,
    sofMidRow
  );

  /// <summary>The three textures of a side</summary>
  TScriptSidePart = (sspTop, sspBottom, sspMiddle);

  /// <summary>The flags of a line that scripts can read and write (the engine knows where each one is kept)</summary>
  TScriptLineFlag = (slfBlocking, slfBlockMonsters, slfTriggerScripts, slfTransparent);

  /// <summary>The two planes of a sector</summary>
  TScriptPlane = (splFloor, splCeiling);

  /// <summary>The texture offsets of a sector that scripts can read and write (Doom and Strife only)</summary>
  TScriptSectorOffset = (ssoFloorX, ssoFloorY, ssoCeilingX, ssoCeilingY);

  /// <summary>The rotation of the textures of a sector (the angle and the centre of the rotation of each plane)</summary>
  TScriptSectorAngle = (
    ssaFloor, ssaFloorX, ssaFloorY, ssaCeiling, ssaCeilingX, ssaCeilingY
  );

  /// <summary>
  ///   The flags of a sector as scripts see them: ssfInterpolate and ssfFog are true when the
  ///   engine does NOT have its flag of "no interpolation" and "no fog"
  /// </summary>
  TScriptSectorFlag = (ssfRippleFloor, ssfRippleCeiling, ssfInterpolate, ssfFog);

  /// <summary>The numbers of a sector that scripts can read and write besides heights and light</summary>
  TScriptSectorValue = (ssvGravity, ssvWindThrust, ssvWindAngle);

  /// <summary>
  ///   The geometry of the level for the vertex, side, line and sector functions of the scripts. The
  ///   indexes arrive already checked against the counts (except where a method says it does not
  ///   check); a game that has no tag on its lines answers 0 and ignores the writes
  /// </summary>
  IScriptWorld = interface
    /// <summary>
    /// Number of vertices in the level.
    /// </summary>
    ['{2E6A91C4-5D07-4B83-A1F9-C80D36E47B52}']
    function VertexCount: Integer;
    /// <summary>
    /// X coordinate of a vertex in fixed point 16.16 map units.
    /// </summary>
    /// <param name="AIndex">Vertex index, already checked against VertexCount.</param>
    function VertexX(const AIndex: Integer): Integer;
    /// <summary>
    /// Y coordinate of a vertex in fixed point 16.16 map units.
    /// </summary>
    /// <param name="AIndex">Vertex index, already checked against VertexCount.</param>
    function VertexY(const AIndex: Integer): Integer;
    /// <summary>
    /// Number of sides (sidedefs) in the level.
    /// </summary>
    function SideCount: Integer;
    /// <summary>
    /// Reads a texture or row offset of a side.
    /// </summary>
    /// <param name="AIndex">Side index, already checked.</param>
    /// <param name="AKind">
    ///   Which offset; sofMidRow never reaches the world, the library maps it to sofBottomRow.
    /// </param>
    function SideOffset(const AIndex: Integer; const AKind: TScriptSideOffset): Integer;
    /// <summary>
    /// Writes a texture or row offset of a side.
    /// </summary>
    /// <param name="AIndex">Side index, already checked.</param>
    /// <param name="AKind">Which offset; sofMidRow never reaches the world.</param>
    /// <param name="AValue">New offset.</param>
    procedure SetSideOffset(const AIndex: Integer; const AKind: TScriptSideOffset; const AValue: Integer);
    /// <summary>The name of the texture, empty for no texture (the "-" of the engine and a texture that is not valid)</summary>
    function SideTexture(const AIndex: Integer; const APart: TScriptSidePart): string;
    /// <summary>Sets a texture by name; a name that is no texture changes nothing</summary>
    procedure SetSideTexture(const AIndex: Integer; const APart: TScriptSidePart; const AName: string);
    /// <summary>The sector of a side (the old code did not check that the side has one)</summary>
    function SideSectorId(const AIndex: Integer): Integer;
    /// <summary>
    /// Number of lines (linedefs) in the level.
    /// </summary>
    function LineCount: Integer;
    /// <summary>The number of the first (or second) vertex of a line, as the pointer difference gives it</summary>
    function LineVertex(const AIndex: Integer; const ASecond: Boolean): Integer;
    /// <summary>
    /// Horizontal extent of a line (its dx) in map units.
    /// </summary>
    function LineDeltaX(const AIndex: Integer): Integer;
    /// <summary>
    /// Vertical extent of a line (its dy) in map units.
    /// </summary>
    function LineDeltaY(const AIndex: Integer): Integer;
    /// <summary>
    /// Special (action) number of a line.
    /// </summary>
    function LineSpecial(const AIndex: Integer): Integer;
    /// <summary>
    /// Sets the special (action) number of a line.
    /// </summary>
    procedure SetLineSpecial(const AIndex: Integer; const AValue: Integer);
    /// <summary>One of the five arguments of a line (0 to 4)</summary>
    function LineArgument(const AIndex: Integer; const AArgument: Integer): Integer;
    /// <summary>
    /// Writes one of the five arguments of a line.
    /// </summary>
    /// <param name="AIndex">Line index, already checked.</param>
    /// <param name="AArgument">Argument position, 0 to 4.</param>
    /// <param name="AValue">Low byte stored as the argument.</param>
    procedure SetLineArgument(const AIndex: Integer; const AArgument: Integer; const AValue: Byte);
    /// <summary>
    /// Reads the tag of a line; a game that has no line tag answers 0.
    /// </summary>
    function LineTag(const AIndex: Integer): Integer;
    /// <summary>
    /// Sets the tag of a line; a game that has no line tag ignores the write.
    /// </summary>
    procedure SetLineTag(const AIndex: Integer; const AValue: Integer);
    /// <summary>
    /// Tests one of the line flags that scripts can see.
    /// </summary>
    function LineHasFlag(const AIndex: Integer; const AFlag: TScriptLineFlag): Boolean;
    /// <summary>
    /// Sets or clears one of the line flags that scripts can see.
    /// </summary>
    /// <param name="AValue">True to set the flag.</param>
    procedure SetLineFlag(const AIndex: Integer; const AFlag: TScriptLineFlag; const AValue: Boolean);
    /// <summary>The side number of the front (or back) of a line, -1 if the line has none</summary>
    function LineSideNumber(const AIndex: Integer; const ASecond: Boolean): Integer;
    /// <summary>The sector of the front (or back) of a line, SCRIPT_WORLD_NO_SECTOR if the line has none</summary>
    function LineSectorId(const AIndex: Integer; const ASecond: Boolean): Integer;
    /// <summary>
    /// Number of sectors in the level.
    /// </summary>
    function SectorCount: Integer;
    /// <summary>
    /// Reads the floor or ceiling height of a sector in fixed point 16.16 units.
    /// </summary>
    /// <param name="AIndex">Sector index, already checked.</param>
    /// <param name="APlane">Floor or ceiling.</param>
    function SectorHeight(const AIndex: Integer; const APlane: TScriptPlane): Integer;
    /// <summary>Sets a height and lets the engine react (things in the sector are moved or crushed)</summary>
    procedure SetSectorHeight(const AIndex: Integer; const APlane: TScriptPlane; const AValue: Integer);
    /// <summary>The name of the flat, empty for a flat number that is not valid</summary>
    function SectorPicture(const AIndex: Integer; const APlane: TScriptPlane): string;
    /// <summary>Sets a flat by name; a name that is no flat changes nothing</summary>
    procedure SetSectorPicture(const AIndex: Integer; const APlane: TScriptPlane; const AName: string);
    /// <summary>
    /// Light level of a sector.
    /// </summary>
    function SectorLightLevel(const AIndex: Integer): Integer;
    /// <summary>
    /// Sets the light level of a sector.
    /// </summary>
    /// <param name="AValue">Light level; the library only passes 0..255.</param>
    procedure SetSectorLightLevel(const AIndex: Integer; const AValue: Integer);
    /// <summary>
    /// Special number of a sector.
    /// </summary>
    function SectorSpecial(const AIndex: Integer): Integer;
    /// <summary>
    /// Tag of a sector.
    /// </summary>
    function SectorTag(const AIndex: Integer): Integer;
    /// <summary>
    /// Sets the tag of a sector.
    /// </summary>
    procedure SetSectorTag(const AIndex: Integer; const AValue: Integer);
    /// <summary>How many things the sector has in its list</summary>
    function SectorActorCount(const AIndex: Integer): Integer;
    /// <summary>The keys of the things of the sector, in the order of its list</summary>
    function SectorActorKeys(const AIndex: Integer): TArray<Cardinal>;
    /// <summary>
    /// Number of lines that touch a sector.
    /// </summary>
    function SectorLineCount(const AIndex: Integer): Integer;
    /// <summary>The number of a line of the sector (AOrder from 0 to SectorLineCount - 1)</summary>
    function SectorLineNumber(const AIndex: Integer; const AOrder: Integer): Integer;
    /// <summary>
    /// Reads a texture offset of a sector plane.
    /// </summary>
    /// <param name="AIndex">Sector index, already checked.</param>
    /// <param name="AKind">Floor or ceiling, X or Y.</param>
    function SectorOffset(const AIndex: Integer; const AKind: TScriptSectorOffset): Integer;
    /// <summary>
    /// Writes a texture offset of a sector plane.
    /// </summary>
    /// <param name="AIndex">Sector index, already checked.</param>
    /// <param name="AKind">Floor or ceiling, X or Y.</param>
    /// <param name="AValue">New offset.</param>
    procedure SetSectorOffset(const AIndex: Integer; const AKind: TScriptSectorOffset; const AValue: Integer);
    /// <summary>The angles are 32 bit: the engine keeps the unsigned value, here it is the same bits</summary>
    function SectorAngle(const AIndex: Integer; const AKind: TScriptSectorAngle): Integer;
    /// <summary>Sets an angle and asks for the interpolation of the rotation</summary>
    procedure SetSectorAngle(const AIndex: Integer; const AKind: TScriptSectorAngle; const AValue: Integer);
    /// <summary>
    /// Reads one of the sector flags (ripple floor, ripple ceiling, interpolate, fog).
    /// </summary>
    /// <param name="AIndex">Sector index, already checked.</param>
    /// <param name="AFlag">
    ///   Flag to read; interpolate and fog are true when the engine's no-interpolation and no-fog
    ///   flags are not set.
    /// </param>
    function SectorFlag(const AIndex: Integer; const AFlag: TScriptSectorFlag): Boolean;
    /// <summary>
    /// Sets one of the sector flags.
    /// </summary>
    /// <param name="AIndex">Sector index, already checked.</param>
    /// <param name="AFlag">Flag to set.</param>
    /// <param name="AValue">Value for the flag, in the script sense (see TScriptSectorFlag).</param>
    procedure SetSectorFlag(const AIndex: Integer; const AFlag: TScriptSectorFlag; const AValue: Boolean);
    /// <summary>
    /// Reads a sector number: gravity, wind thrust or wind angle.
    /// </summary>
    /// <param name="AIndex">Sector index, already checked.</param>
    /// <param name="AKind">
    ///   Which value; the wind angle is returned with the same bits as the engine's unsigned angle.
    /// </param>
    function SectorValue(const AIndex: Integer; const AKind: TScriptSectorValue): Integer;
    /// <summary>
    /// Writes a sector number: gravity, wind thrust or wind angle.
    /// </summary>
    /// <param name="AIndex">Sector index, already checked.</param>
    /// <param name="AKind">Which value.</param>
    /// <param name="AValue">New value.</param>
    procedure SetSectorValue(const AIndex: Integer; const AKind: TScriptSectorValue; const AValue: Integer);
    /// <summary>The number of the sector of the 3D floor (midsec) as the engine keeps it, not checked</summary>
    function SectorMidSector(const AIndex: Integer): Integer;
    /// <summary>The sector that gives the slope, SCRIPT_WORLD_NO_SECTOR if there is none</summary>
    function SectorSlopeSectorId(const AIndex: Integer): Integer;
    /// <summary>The name of the flat of the sky</summary>
    function SkyPicture: string;
    /// <summary>Moves floor and ceiling together by ADelta</summary>
    procedure MoveSectorZ(const AIndex: Integer; const ADelta: Integer);
    /// <summary>Plays a sound from the origin of the sector (the name is a sound or a random list)</summary>
    procedure PlaySectorSound(const AIndex: Integer; const AName: string);
    /// <summary>Gives the floor the plane of three points (x, y, z of each, fixed point)</summary>
    procedure SetFloorSlope(const AIndex: Integer; const AX1, AY1, AZ1, AX2, AY2, AZ2, AX3, AY3, AZ3: Integer);
    /// <summary>
    /// Gives the ceiling the plane through three points.
    /// </summary>
    /// <param name="AIndex">Sector index, already checked.</param>
    /// <param name="AX1">X of the first point (fixed point).</param>
    /// <param name="AY1">Y of the first point.</param>
    /// <param name="AZ1">Z of the first point.</param>
    /// <param name="AX2">X of the second point.</param>
    /// <param name="AY2">Y of the second point.</param>
    /// <param name="AZ2">Z of the second point.</param>
    /// <param name="AX3">X of the third point.</param>
    /// <param name="AY3">Y of the third point.</param>
    /// <param name="AZ3">Z of the third point.</param>
    procedure SetCeilingSlope(const AIndex: Integer; const AX1, AY1, AZ1, AX2, AY2, AZ2, AX3, AY3, AZ3: Integer);
  end;

  /// <summary>
  ///   The vertex functions of the scripts (the methods are called by the interpreter and, for the
  ///   properties of the classes of the scripts, by psi_game)
  /// </summary>
  IScriptVertices = interface(IScriptFunctionSection)
    ['{9C37D1A8-60FE-4B25-8A41-D7E2B5F90C36}']
    /// <summary>The handle of the vertex (its number plus one), or SCRIPT_INVALID_ID</summary>
    function TVertex(const AId: Integer): Integer;
    /// <summary>
    /// Reads the X coordinate of a vertex.
    /// </summary>
    /// <returns>Fixed point 16.16 value, 0 if the vertex does not exist.</returns>
    function GetVertexX(const AVertex: Integer): Integer;
    /// <summary>
    /// Reads the Y coordinate of a vertex.
    /// </summary>
    /// <returns>Fixed point 16.16 value, 0 if the vertex does not exist.</returns>
    function GetVertexY(const AVertex: Integer): Integer;
    /// <summary>
    /// Tells whether the vertex index is between 0 and the vertex count minus one.
    /// </summary>
    function IsValidVertex(const AVertex: Integer): Boolean;
    /// <summary>
    /// Gives the number of vertices.
    /// </summary>
    function GetVertexCount: Integer;
  end;

  /// <summary>The side functions of the scripts</summary>
  IScriptSides = interface(IScriptFunctionSection)
    /// <summary>
    /// Gives the handle of a side, its index plus one.
    /// </summary>
    /// <returns>The handle, or SCRIPT_INVALID_ID for an index that is not a side.</returns>
    ['{4B81E6F3-A92D-4D70-B5C8-1E63F0A7D924}']
    function TSide(const AId: Integer): Integer;
    /// <summary>
    /// Reads an offset of a side.
    /// </summary>
    /// <returns>The offset, 0 for an invalid side; sofMidRow reads the bottom row offset.</returns>
    function GetOffset(const ASide: Integer; const AKind: TScriptSideOffset): Integer;
    /// <summary>
    /// Writes an offset of a side; ignored for an invalid side. sofMidRow writes the bottom row
    /// offset.
    /// </summary>
    procedure SetOffset(const ASide: Integer; const AKind: TScriptSideOffset; const AValue: Integer);
    /// <summary>
    /// Reads the name of a side texture.
    /// </summary>
    /// <returns>The name, empty for no texture or an invalid side.</returns>
    function GetTexture(const ASide: Integer; const APart: TScriptSidePart): string;
    /// <summary>
    /// Sets a side texture by name; an unknown texture name changes nothing, an invalid side is
    /// ignored.
    /// </summary>
    procedure SetTexture(const ASide: Integer; const APart: TScriptSidePart; const AName: string);
    /// <summary>
    /// Reads the sector of a side.
    /// </summary>
    /// <returns>The sector index, SCRIPT_INVALID_ID for an invalid side.</returns>
    function GetSideSector(const ASide: Integer): Integer;
    /// <summary>
    /// Tells whether the side index is between 0 and the side count minus one.
    /// </summary>
    function IsValidSide(const ASide: Integer): Boolean;
    /// <summary>
    /// Gives the number of sides.
    /// </summary>
    function GetSideCount: Integer;
  end;

  /// <summary>The line functions of the scripts</summary>
  IScriptLines = interface(IScriptFunctionSection)
    /// <summary>
    /// Gives the handle of a line, its index plus one.
    /// </summary>
    /// <returns>The handle, or SCRIPT_INVALID_ID for an index that is not a line.</returns>
    ['{D5260B9E-37F1-4C48-9A6D-82C4E1B7A053}']
    function TLine(const AId: Integer): Integer;
    /// <summary>
    /// Reads the first vertex of a line.
    /// </summary>
    /// <returns>The vertex index, SCRIPT_INVALID_ID for an invalid line.</returns>
    function GetLineVertex1(const ALine: Integer): Integer;
    /// <summary>
    /// Reads the second vertex of a line.
    /// </summary>
    /// <returns>The vertex index, SCRIPT_INVALID_ID for an invalid line.</returns>
    function GetLineVertex2(const ALine: Integer): Integer;
    /// <summary>
    /// Reads the special number of a line, 0 for an invalid line.
    /// </summary>
    function GetLineSpecial(const ALine: Integer): Integer;
    /// <summary>
    /// Sets the special number of a line; ignored for an invalid line.
    /// </summary>
    procedure SetLineSpecial(const ALine: Integer; const ASpecial: Integer);
    /// <summary>
    /// Reads the dx of a line in map units, 0 for an invalid line.
    /// </summary>
    function GetLineDX(const ALine: Integer): Integer;
    /// <summary>
    /// Reads the dy of a line in map units, 0 for an invalid line.
    /// </summary>
    function GetLineDY(const ALine: Integer): Integer;
    /// <summary>
    /// Reads an argument of a line.
    /// </summary>
    /// <param name="AArgument">Position 0 to 4.</param>
    /// <returns>The low byte of the argument, 0 for an invalid line.</returns>
    function GetLineArgument(const ALine: Integer; const AArgument: Integer): Byte;
    /// <summary>
    /// Writes an argument of a line; ignored for an invalid line.
    /// </summary>
    procedure SetLineArgument(const ALine: Integer; const AArgument: Integer; const AValue: Byte);
    /// <summary>
    /// Reads the line tag, 0 for an invalid line.
    /// </summary>
    function GetLineTag(const ALine: Integer): Integer;
    /// <summary>
    /// Sets the line tag; ignored for an invalid line.
    /// </summary>
    procedure SetLineTag(const ALine: Integer; const ATag: Integer);
    /// <summary>
    /// Tests a line flag, False for an invalid line.
    /// </summary>
    function GetLineFlag(const ALine: Integer; const AFlag: TScriptLineFlag): Boolean;
    /// <summary>
    /// Sets or clears a line flag. For the blocking and transparent flags the line must have two
    /// sides; the trigger-scripts flag has no such condition.
    /// </summary>
    procedure SetLineFlag(const ALine: Integer; const AFlag: TScriptLineFlag; const AValue: Boolean);
    /// <summary>
    /// Reads the side number of the front of a line.
    /// </summary>
    /// <returns>The side number, -1 if the line has none, SCRIPT_INVALID_ID for an invalid line.</returns>
    function GetLineFrontSide(const ALine: Integer): Integer;
    /// <summary>
    /// Reads the side number of the back of a line.
    /// </summary>
    /// <returns>The side number, -1 if the line has none, SCRIPT_INVALID_ID for an invalid line.</returns>
    function GetLineBackSide(const ALine: Integer): Integer;
    /// <summary>
    /// Reads the sector in front of a line.
    /// </summary>
    /// <returns>The sector index, SCRIPT_INVALID_ID if the line is invalid or has no front sector.</returns>
    function GetLineFrontSector(const ALine: Integer): Integer;
    /// <summary>
    /// Reads the sector behind a line.
    /// </summary>
    /// <returns>The sector index, SCRIPT_INVALID_ID if the line is invalid or has no back sector.</returns>
    function GetLineBackSector(const ALine: Integer): Integer;
    /// <summary>
    /// Tells whether the line index is between 0 and the line count minus one.
    /// </summary>
    function IsValidLine(const ALine: Integer): Boolean;
    /// <summary>
    /// Gives the number of lines.
    /// </summary>
    function GetLineCount: Integer;
  end;

  /// <summary>
  ///   The sector functions of the scripts (the names are the ones of the old PS_* without the
  ///   prefix: the properties of the classes of the scripts in psi_game call them)
  /// </summary>
  IScriptSectors = interface(IScriptFunctionSection)
    /// <summary>
    /// Gives the handle of a sector, its index plus one.
    /// </summary>
    /// <returns>The handle, or SCRIPT_INVALID_ID for an index that is not a sector.</returns>
    ['{A3F6C28D-5B14-4E97-9D0A-62E81C7B4F35}']
    function TSector(const AId: Integer): Integer;
    /// <summary>
    /// Reads the floor height in fixed point 16.16 units, 0 for an invalid sector.
    /// </summary>
    function GetSectorFloorHeight(const ASector: Integer): Integer;
    /// <summary>
    /// Sets the floor height; the engine reacts by moving or crushing the things in the sector.
    /// Ignored for an invalid sector.
    /// </summary>
    procedure SetSectorFloorHeight(const ASector: Integer; const AValue: Integer);
    /// <summary>
    /// Reads the ceiling height in fixed point 16.16 units, 0 for an invalid sector.
    /// </summary>
    function GetSectorCeilingHeight(const ASector: Integer): Integer;
    /// <summary>
    /// Sets the ceiling height; the engine reacts by moving or crushing the things in the sector.
    /// Ignored for an invalid sector.
    /// </summary>
    procedure SetSectorCeilingHeight(const ASector: Integer; const AValue: Integer);
    /// <summary>
    /// Reads the name of the floor flat.
    /// </summary>
    /// <returns>The name, empty for an invalid sector or flat.</returns>
    function GetSectorFloorPicture(const ASector: Integer): string;
    /// <summary>
    /// Sets the floor flat by name; an unknown name changes nothing.
    /// </summary>
    procedure SetSectorFloorPicture(const ASector: Integer; const AName: string);
    /// <summary>
    /// Reads the name of the ceiling flat.
    /// </summary>
    /// <returns>The name, empty for an invalid sector or flat.</returns>
    function GetSectorCeilingPicture(const ASector: Integer): string;
    /// <summary>
    /// Sets the ceiling flat by name; an unknown name changes nothing.
    /// </summary>
    procedure SetSectorCeilingPicture(const ASector: Integer; const AName: string);
    /// <summary>
    /// Reads the light level of a sector.
    /// </summary>
    /// <returns>The level, SCRIPT_INVALID_ID for an invalid sector.</returns>
    function GetSectorLightLevel(const ASector: Integer): Integer;
    /// <summary>
    /// Sets the light level: 0 to 255 are stored, 256 is stored as 255, any other value is ignored.
    /// </summary>
    procedure SetSectorLightLevel(const ASector: Integer; const AValue: Integer);
    /// <summary>
    /// Reads the special number of a sector, 0 for an invalid sector.
    /// </summary>
    function GetSectorSpecial(const ASector: Integer): Integer;
    /// <summary>
    /// Reads the tag of a sector, 0 for an invalid sector.
    /// </summary>
    function GetSectorTag(const ASector: Integer): Integer;
    /// <summary>
    /// Sets the tag of a sector; ignored for an invalid sector.
    /// </summary>
    procedure SetSectorTag(const ASector: Integer; const AValue: Integer);
    /// <summary>
    /// Lists the keys of the actors in the sector, in the order of the sector's thing list.
    /// </summary>
    /// <returns>Empty for an invalid sector.</returns>
    function GetSectorActors(const ASector: Integer): TArray<Cardinal>;
    /// <summary>
    /// Counts the actors in the sector, 0 for an invalid sector.
    /// </summary>
    function GetSectorNumActors(const ASector: Integer): Integer;
    /// <summary>
    /// Lists the lines of the sector.
    /// </summary>
    /// <returns>The line indexes, empty for an invalid sector.</returns>
    function GetSectorLines(const ASector: Integer): TArray<Integer>;
    /// <summary>
    /// Counts the lines of the sector, 0 for an invalid sector.
    /// </summary>
    function GetSectorNumLines(const ASector: Integer): Integer;
    /// <summary>
    /// Reads the X offset of the floor texture, 0 for an invalid sector.
    /// </summary>
    function GetSectorFloorXOffset(const ASector: Integer): Integer;
    /// <summary>
    /// Sets the X offset of the floor texture.
    /// </summary>
    procedure SetSectorFloorXOffset(const ASector: Integer; const AValue: Integer);
    /// <summary>
    /// Reads the Y offset of the floor texture, 0 for an invalid sector.
    /// </summary>
    function GetSectorFloorYOffset(const ASector: Integer): Integer;
    /// <summary>
    /// Sets the Y offset of the floor texture.
    /// </summary>
    procedure SetSectorFloorYOffset(const ASector: Integer; const AValue: Integer);
    /// <summary>
    /// Reads the X offset of the ceiling texture, 0 for an invalid sector.
    /// </summary>
    function GetSectorCeilingXOffset(const ASector: Integer): Integer;
    /// <summary>
    /// Sets the X offset of the ceiling texture.
    /// </summary>
    procedure SetSectorCeilingXOffset(const ASector: Integer; const AValue: Integer);
    /// <summary>
    /// Reads the Y offset of the ceiling texture, 0 for an invalid sector.
    /// </summary>
    function GetSectorCeilingYOffset(const ASector: Integer): Integer;
    /// <summary>
    /// Sets the Y offset of the ceiling texture.
    /// </summary>
    procedure SetSectorCeilingYOffset(const ASector: Integer; const AValue: Integer);
    /// <summary>
    /// Reads the rotation angle of the floor texture as an unsigned 32 bit angle, 0 for an invalid
    /// sector.
    /// </summary>
    function GetSectorFloorAngle(const ASector: Integer): Cardinal;
    /// <summary>
    /// Sets the rotation angle of the floor texture.
    /// </summary>
    procedure SetSectorFloorAngle(const ASector: Integer; const AValue: Cardinal);
    /// <summary>
    /// Reads the X of the centre of the floor texture rotation, 0 for an invalid sector.
    /// </summary>
    function GetSectorFloorAngleX(const ASector: Integer): Integer;
    /// <summary>
    /// Sets the X of the centre of the floor texture rotation.
    /// </summary>
    procedure SetSectorFloorAngleX(const ASector: Integer; const AValue: Integer);
    /// <summary>
    /// Reads the Y of the centre of the floor texture rotation, 0 for an invalid sector.
    /// </summary>
    function GetSectorFloorAngleY(const ASector: Integer): Integer;
    /// <summary>
    /// Sets the Y of the centre of the floor texture rotation.
    /// </summary>
    procedure SetSectorFloorAngleY(const ASector: Integer; const AValue: Integer);
    /// <summary>
    /// Reads the rotation angle of the ceiling texture as an unsigned 32 bit angle, 0 for an invalid
    /// sector.
    /// </summary>
    function GetSectorCeilingAngle(const ASector: Integer): Cardinal;
    /// <summary>
    /// Sets the rotation angle of the ceiling texture.
    /// </summary>
    procedure SetSectorCeilingAngle(const ASector: Integer; const AValue: Cardinal);
    /// <summary>
    /// Reads the X of the centre of the ceiling texture rotation, 0 for an invalid sector.
    /// </summary>
    function GetSectorCeilingAngleX(const ASector: Integer): Integer;
    /// <summary>
    /// Sets the X of the centre of the ceiling texture rotation.
    /// </summary>
    procedure SetSectorCeilingAngleX(const ASector: Integer; const AValue: Integer);
    /// <summary>
    /// Reads the Y of the centre of the ceiling texture rotation, 0 for an invalid sector.
    /// </summary>
    function GetSectorCeilingAngleY(const ASector: Integer): Integer;
    /// <summary>
    /// Sets the Y of the centre of the ceiling texture rotation.
    /// </summary>
    procedure SetSectorCeilingAngleY(const ASector: Integer; const AValue: Integer);
    /// <summary>
    /// Tells whether the floor ripples; False for an invalid sector.
    /// </summary>
    function GetSectorRippleFloor(const ASector: Integer): Boolean;
    /// <summary>
    /// Sets whether the floor ripples.
    /// </summary>
    procedure SetSectorRippleFloor(const ASector: Integer; const AValue: Boolean);
    /// <summary>
    /// Tells whether the ceiling ripples; False for an invalid sector.
    /// </summary>
    function GetSectorRippleCeiling(const ASector: Integer): Boolean;
    /// <summary>
    /// Sets whether the ceiling ripples.
    /// </summary>
    procedure SetSectorRippleCeiling(const ASector: Integer; const AValue: Boolean);
    /// <summary>
    /// Tells whether the sector is interpolated; False for an invalid sector.
    /// </summary>
    function GetSectorInterpolate(const ASector: Integer): Boolean;
    /// <summary>
    /// Sets whether the sector is interpolated.
    /// </summary>
    procedure SetSectorInterpolate(const ASector: Integer; const AValue: Boolean);
    /// <summary>
    /// Tells whether the sector has fog; False for an invalid sector.
    /// </summary>
    function GetSectorFog(const ASector: Integer): Boolean;
    /// <summary>
    /// Sets whether the sector has fog.
    /// </summary>
    procedure SetSectorFog(const ASector: Integer; const AValue: Boolean);
    /// <summary>
    /// Reads the gravity of the sector.
    /// </summary>
    /// <returns>The value; 65536 for an invalid sector.</returns>
    function GetSectorGravity(const ASector: Integer): Integer;
    /// <summary>
    /// Sets the gravity of the sector; ignored for an invalid sector.
    /// </summary>
    procedure SetSectorGravity(const ASector: Integer; const AValue: Integer);
    /// <summary>
    /// Reads the wind thrust of the sector.
    /// </summary>
    /// <returns>The value; 65536 for an invalid sector (the library reuses the gravity constant).</returns>
    function GetSectorWindThrust(const ASector: Integer): Integer;
    /// <summary>
    /// Sets the wind thrust of the sector.
    /// </summary>
    procedure SetSectorWindThrust(const ASector: Integer; const AValue: Integer);
    /// <summary>
    /// Reads the wind angle of the sector as an unsigned 32 bit value.
    /// </summary>
    /// <returns>The angle; 65536 for an invalid sector (the library reuses the gravity constant).</returns>
    function GetSectorWindAngle(const ASector: Integer): Cardinal;
    /// <summary>
    /// Sets the wind angle of the sector.
    /// </summary>
    procedure SetSectorWindAngle(const ASector: Integer; const AValue: Cardinal);
    /// <summary>
    /// Reads the sector that gives the 3D floor of this one.
    /// </summary>
    /// <returns>The sector index, SCRIPT_INVALID_ID if it is out of range or the sector is invalid.</returns>
    function GetSectorMidSector(const ASector: Integer): Integer;
    /// <summary>
    /// Reads the sector that gives the slope of this one.
    /// </summary>
    /// <returns>The sector index, SCRIPT_INVALID_ID if there is none or the sector is invalid.</returns>
    function GetSectorSlopeSector(const ASector: Integer): Integer;
    /// <summary>
    /// Gives the name of the flat of the sky.
    /// </summary>
    function SkyPicture: string;
    /// <summary>
    /// Tells whether the sector index is between 0 and the sector count minus one.
    /// </summary>
    function IsValidSector(const ASector: Integer): Boolean;
    /// <summary>
    /// Gives the number of sectors.
    /// </summary>
    function GetSectorCount: Integer;
    /// <summary>
    /// Finds the sectors with a tag.
    /// </summary>
    /// <returns>The sector indexes in ascending order, empty if none.</returns>
    function FindSectorsFromTag(const ATag: Integer): TArray<Integer>;
    /// <summary>
    /// Plays a sound by name from the sector; ignored if the sector is invalid or the name is empty.
    /// </summary>
    procedure SectorPlaySound(const ASector: Integer; const AName: string);
    /// <summary>
    /// Moves floor and ceiling of the sector together by a delta in fixed point 16.16 units; ignored
    /// for an invalid sector.
    /// </summary>
    procedure SectorMoveZ(const ASector: Integer; const ADelta: Integer);
    /// <summary>
    /// Gives the floor the plane through three points; ignored for an invalid sector.
    /// </summary>
    /// <param name="ASector">Sector index.</param>
    /// <param name="AX1">X of the first point (fixed point).</param>
    /// <param name="AY1">Y of the first point.</param>
    /// <param name="AZ1">Z of the first point.</param>
    /// <param name="AX2">X of the second point.</param>
    /// <param name="AY2">Y of the second point.</param>
    /// <param name="AZ2">Z of the second point.</param>
    /// <param name="AX3">X of the third point.</param>
    /// <param name="AY3">Y of the third point.</param>
    /// <param name="AZ3">Z of the third point.</param>
    procedure SetSectorFloorSlope(const ASector: Integer; const AX1, AY1, AZ1, AX2, AY2, AZ2, AX3, AY3, AZ3: Integer);
    /// <summary>
    /// Gives the ceiling the plane through three points; ignored for an invalid sector.
    /// </summary>
    /// <param name="ASector">Sector index.</param>
    /// <param name="AX1">X of the first point (fixed point).</param>
    /// <param name="AY1">Y of the first point.</param>
    /// <param name="AZ1">Z of the first point.</param>
    /// <param name="AX2">X of the second point.</param>
    /// <param name="AY2">Y of the second point.</param>
    /// <param name="AZ2">Z of the second point.</param>
    /// <param name="AX3">X of the third point.</param>
    /// <param name="AY3">Y of the third point.</param>
    /// <param name="AZ3">Z of the third point.</param>
    procedure SetSectorCeilingSlope(const ASector: Integer; const AX1, AY1, AZ1, AX2, AY2, AZ2, AX3, AY3, AZ3: Integer);
  end;

implementation

end.
