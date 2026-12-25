{******************************************************************************}
{                                                                              }
{  DelphiDoom: WAD library - file system of id Tech 4: the order of the search }
{  list after a restart in pure mode                                           }
{                                                                              }
{  Port of the restartChecksums block of idFileSystemLocal::Startup            }
{  (framework\FileSystem.cpp, id Software, GPL v3). Copyright (C) 1999-2011 id }
{  Software LLC, a ZeniMax Media company.                                      }
{                                                                              }
{  Based on the Doom 3 GPL Source Code (id Software). This unit is derived     }
{  from it and is therefore available under the GNU General Public License,    }
{  version 3 or (at your option) any later version, with the additional terms  }
{  of the Doom 3 Source Code License (Reference\doom3\COPYING.txt:             }
{  preservation of legal notices and trademarks, no use of the licensors'      }
{  names for publicity, warranty disclaimer). The repository as a whole is     }
{  GPL v2 or later.                                                            }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Wad.Fs.PureRestartOrder;

{$I DelphiDoom.Wad.inc}

interface

uses
  System.Generics.Collections, DelphiDoom.Wad.Fs.Intf;

type
  /// <summary>
  ///   Puts the paks that a server asked for in the order it asked for them: a pak that is wanted but comes before
  ///   its turn goes to the end of the whole search list and is met again later. Folders and the other paks stay
  ///   where they are
  /// </summary>
  TGamePureRestartOrder = class
  public
    /// <summary>
    ///   Works out the new order of the search list
    /// </summary>
    /// <param name="ASearch">The search list, first searched first: the pak, or nil for a folder.</param>
    /// <param name="AChecksums">The checksums of the server, in its order.</param>
    /// <param name="AOrder">Receives the positions of <c>ASearch</c> in the new order.</param>
    /// <param name="AServerPositions">Receives the positions of <c>ASearch</c> of the paks of the lock, in order.</param>
    /// <returns>False when the order cannot be reached (a fatal error in the original).</returns>
    /// <remarks>
    ///   The original turns for ever when two or more wanted paks follow a checksum that is not in the list: here
    ///   that is a failure too
    /// </remarks>
    class function TryArrange(const ASearch: TArray<IGamePack>; const AChecksums: TArray<Cardinal>;
      out AOrder: TArray<Integer>; out AServerPositions: TArray<Integer>): Boolean; static;
  end;

implementation

{ TGamePureRestartOrder }

class function TGamePureRestartOrder.TryArrange(const ASearch: TArray<IGamePack>;
  const AChecksums: TArray<Cardinal>; out AOrder: TArray<Integer>; out AServerPositions: TArray<Integer>): Boolean;
var
  LOrder, LServer: TList<Integer>;
  LRemaining: TList<Cardinal>;
  LIndex, LPosition, LWanted, LMoves: Integer;
  LPack: IGamePack;
begin
  LOrder := nil;
  LServer := nil;
  LRemaining := nil;
  try
    LOrder := TList<Integer>.Create;
    LServer := TList<Integer>.Create;
    LRemaining := TList<Cardinal>.Create;
    for LIndex := 0 to High(ASearch) do
      LOrder.Add(LIndex);
    LRemaining.AddRange(AChecksums);
    LPosition := 0;
    LMoves := 0;
    while (LRemaining.Count > 0) and (LPosition < LOrder.Count) do
    begin
      LPack := ASearch[LOrder[LPosition]];
      LWanted := -1;
      if Assigned(LPack) then
        LWanted := LRemaining.IndexOf(LPack.Checksum);
      if LWanted > 0 then
      begin
        // not its turn yet: to the end of the search list; a whole turn without progress never ends
        Inc(LMoves);
        if (LPosition = LOrder.Count - 1) or (LMoves > LOrder.Count) then
          Break;
        LOrder.Move(LPosition, LOrder.Count - 1);
        Continue;
      end;
      if LWanted = 0 then
      begin
        LServer.Add(LOrder[LPosition]);
        LRemaining.Delete(0);
      end;
      LMoves := 0;
      Inc(LPosition);
    end;
    Result := LRemaining.Count = 0;
    AOrder := LOrder.ToArray;
    AServerPositions := LServer.ToArray;
  finally
    LRemaining.Free;
    LServer.Free;
    LOrder.Free;
  end;
end;

end.
