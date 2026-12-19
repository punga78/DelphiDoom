{******************************************************************************}
{                                                                              }
{  DelphiDoom: engine - the lumps for the classes of the engine                }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
{$I Doom32.inc}
unit DelphiDoom.Engine.Wad.Lumps;

interface

uses
  DelphiDoom.Engine.Wad.Lumps.Intf;

type
  /// <summary>
  ///   IEngineLumps over w_wad.pas: the directory, the finder and the lump cache stay in that unit
  ///   (lumpcache[] and the PU_* tags belong to the engine), this class is the only place
  ///   where the classes of the engine reach them
  /// </summary>
  TEngineLumps = class(TInterfacedObject, IEngineLumps)
  public
    /// <summary>
    ///   Returns the number of lumps in the directory loaded by w_wad (W_NumLumps).
    /// </summary>
    function Count: Integer;
    /// <summary>
    ///   Looks up the lump named AName with W_CheckNumForName, passing AFlags to the search, and returns its number.
    ///   Returns a negative number when there is no such lump instead of failing.
    /// </summary>
    function CheckNumForName(const AName: string; AFlags: Cardinal = 0): Integer;
    /// <summary>
    ///   Looks up the lump named AName with W_GetNumForName, passing AFlags. Unlike CheckNumForName the engine
    ///   routine treats a missing lump as an error.
    /// </summary>
    function GetNumForName(const AName: string; AFlags: Cardinal = 0): Integer;
    /// <summary>
    ///   Returns the name of lump ALump as a string, converted from the 8 character name stored in the directory.
    /// </summary>
    function NameOf(ALump: Integer): string;
    /// <summary>
    ///   Returns the size in bytes of lump ALump (W_LumpLength).
    /// </summary>
    function LengthOf(ALump: Integer): Integer;
    /// <summary>
    ///   Returns the CRC32 of the data of lump ALump as the text that W_LumpCRC32 gives.
    /// </summary>
    function Crc32Of(ALump: Integer): string;
    /// <summary>
    ///   Returns the content of lump ALump as a string (W_TextLumpNum).
    /// </summary>
    function TextOf(ALump: Integer): string;
    /// <summary>
    ///   Copies the data of lump ALump into the buffer ADestination, which the caller must have sized with LengthOf
    ///   (W_ReadLump).
    /// </summary>
    procedure Read(ALump: Integer; ADestination: Pointer);
    /// <summary>
    ///   Loads lump ALump into the zone memory with purge tag ATag and returns the pointer, or the already cached
    ///   copy (W_CacheLumpNum). The caller releases it by changing the tag or freeing the block.
    /// </summary>
    function Cache(ALump: Integer; ATag: Integer): Pointer;
    /// <summary>
    ///   Adds the WAD file AFileName to the loaded directory while the game runs, as a file of the WAD origin
    ///   (W_RuntimeLoad). Used for example for the PWAD generated from a UDMF map.
    /// </summary>
    procedure RuntimeLoadFile(const AFileName: string);
    /// <summary>
    ///   Reloads the lump directory with W_Reload.
    /// </summary>
    procedure Reload;
  end;

implementation

uses
  w_wad;

{ TEngineLumps }

function TEngineLumps.Count: Integer;
begin
  Result := TWadRoutines.W_NumLumps;
end;

function TEngineLumps.CheckNumForName(const AName: string; AFlags: Cardinal): Integer;
begin
  Result := TWadRoutines.W_CheckNumForName(AName, AFlags);
end;

function TEngineLumps.GetNumForName(const AName: string; AFlags: Cardinal): Integer;
begin
  Result := TWadRoutines.W_GetNumForName(AName, AFlags);
end;

function TEngineLumps.NameOf(ALump: Integer): string;
begin
  Result := TWadRoutines.char8tostring(TWadRoutines.W_GetNameForNum(ALump));
end;

function TEngineLumps.LengthOf(ALump: Integer): Integer;
begin
  Result := TWadRoutines.W_LumpLength(ALump);
end;

function TEngineLumps.Crc32Of(ALump: Integer): string;
begin
  Result := TWadRoutines.W_LumpCRC32(ALump);
end;

function TEngineLumps.TextOf(ALump: Integer): string;
begin
  Result := TWadRoutines.W_TextLumpNum(ALump);
end;

procedure TEngineLumps.Read(ALump: Integer; ADestination: Pointer);
begin
  TWadRoutines.W_ReadLump(ALump, ADestination);
end;

function TEngineLumps.Cache(ALump: Integer; ATag: Integer): Pointer;
begin
  Result := TWadRoutines.W_CacheLumpNum(ALump, ATag);
end;

procedure TEngineLumps.RuntimeLoadFile(const AFileName: string);
begin
  TWadRoutines.W_RuntimeLoad(AFileName, F_ORIGIN_WAD);
end;

procedure TEngineLumps.Reload;
begin
  TWadRoutines.W_Reload;
end;

end.
