{******************************************************************************}
{                                                                              }
{  DelphiDoom: MCP server - where a resource lump goes in a WAD                }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Mcp.LumpPlacer;

{$I DelphiDoom.Mcp.inc}

interface

uses
  System.SysUtils,
  DelphiDoom.Wad.Intf,
  DelphiDoom.Mcp.Resource.Types;

type
  /// <summary>
  ///   Puts a lump in a WAD being changed. Without a namespace the last lump with the name is
  ///   replaced, or the lump is added at the end. In a namespace (sprites, flats) the lump goes
  ///   in the last range of markers of the WAD (S_START/SS_START .. S_END/SS_END, F_START/FF_START
  ///   .. F_END/FF_END), in place of the lump with the same name inside it or before the end
  ///   marker; without a range the markers of a PWAD (SS_ or FF_) are added at the end
  /// </summary>
  TMcpLumpPlacer = class sealed
  strict private
    class function IsOneOf(const AName: string; const ANames: array of string): Boolean; static;
  public
    /// <summary>Puts the lump AName (already checked) with AData in ABuilder</summary>
    class function Put(const ABuilder: IWadBuilder; const AName: string; const AData: TBytes;
      ANamespace: TMcpLumpNamespace): TMcpLumpPlacement; static;
  end;

implementation

const
  SPRITE_STARTS: array[0..1] of string = ('S_START', 'SS_START');
  SPRITE_ENDS: array[0..1] of string = ('S_END', 'SS_END');
  FLAT_STARTS: array[0..1] of string = ('F_START', 'FF_START');
  FLAT_ENDS: array[0..1] of string = ('F_END', 'FF_END');
  ACTION_REPLACED = 'replaced';
  ACTION_ADDED = 'added';
  ACTION_INSERTED = 'inserted';

{ TMcpLumpPlacer }

class function TMcpLumpPlacer.IsOneOf(const AName: string; const ANames: array of string): Boolean;
var
  LName: string;
begin
  for LName in ANames do
    if SameText(AName, LName) then
      Exit(True);
  Result := False;
end;

class function TMcpLumpPlacer.Put(const ABuilder: IWadBuilder; const AName: string; const AData: TBytes;
  ANamespace: TMcpLumpNamespace): TMcpLumpPlacement;
var
  LIndex: Integer;
  LEnd: Integer;
  LStart: Integer;
  LStarts: TArray<string>;
  LEnds: TArray<string>;
begin
  Result := Default(TMcpLumpPlacement);
  if ANamespace = TMcpLumpNamespace.None then
  begin
    LIndex := ABuilder.Count - 1;
    while (LIndex >= 0) and not SameText(ABuilder.LumpNames[LIndex], AName) do
      Dec(LIndex);
    if LIndex >= 0 then
    begin
      ABuilder.ReplaceLump(LIndex, AData);
      Result.Index := LIndex;
      Result.Action := ACTION_REPLACED;
    end
    else
    begin
      Result.Index := ABuilder.AddLump(AName, AData);
      Result.Action := ACTION_ADDED;
    end;
    Exit;
  end;

  if ANamespace = TMcpLumpNamespace.Sprites then
  begin
    LStarts := [SPRITE_STARTS[0], SPRITE_STARTS[1]];
    LEnds := [SPRITE_ENDS[0], SPRITE_ENDS[1]];
  end
  else
  begin
    LStarts := [FLAT_STARTS[0], FLAT_STARTS[1]];
    LEnds := [FLAT_ENDS[0], FLAT_ENDS[1]];
  end;

  // the last end marker that has a start marker before it
  LEnd := ABuilder.Count - 1;
  LStart := -1;
  while LEnd >= 0 do
  begin
    if IsOneOf(ABuilder.LumpNames[LEnd], LEnds) then
    begin
      LStart := LEnd - 1;
      while (LStart >= 0) and not IsOneOf(ABuilder.LumpNames[LStart], LStarts) do
        Dec(LStart);
      if LStart >= 0 then
        Break;
    end;
    Dec(LEnd);
  end;

  if LEnd < 0 then
  begin
    // a PWAD gets the markers that the engines merge with those of the IWAD
    ABuilder.AddLump(LStarts[1], nil);
    Result.Index := ABuilder.AddLump(AName, AData);
    ABuilder.AddLump(LEnds[1], nil);
    Result.Action := ACTION_ADDED;
    Result.MarkersAdded := True;
    Exit;
  end;

  for LIndex := LEnd - 1 downto LStart + 1 do
    if SameText(ABuilder.LumpNames[LIndex], AName) then
    begin
      ABuilder.ReplaceLump(LIndex, AData);
      Result.Index := LIndex;
      Result.Action := ACTION_REPLACED;
      Exit;
    end;
  ABuilder.InsertLump(LEnd, AName, AData);
  Result.Index := LEnd;
  Result.Action := ACTION_INSERTED;
end;

end.
