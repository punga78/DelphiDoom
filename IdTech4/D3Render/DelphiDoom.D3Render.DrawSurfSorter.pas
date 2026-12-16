{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 render world - the order of the ambient surfaces         }
{                                                                              }
{  Port of R_SortDrawSurfs and R_QsortSurfaces (tr_main.cpp) of the Doom 3     }
{  GPL Source Code, with a stable sort. Copyright (C) 1999-2011 id Software    }
{  LLC, a ZeniMax Media company. This unit is derived from the Doom 3 GPL      }
{  source code and is therefore available under the GNU General Public        }
{  License, version 3 or (at your option) any later version, with the          }
{  additional terms of the Doom 3 Source Code License                          }
{  (Reference\doom3\COPYING.txt: preservation of legal notices and             }
{  trademarks, no use of the licensors' names for publicity, warranty          }
{  disclaimer). The repository as a whole is GPL v2 or later.                  }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Render.DrawSurfSorter;

{$I DelphiDoom.D3Render.inc}

interface

uses
  DelphiDoom.D3Render.Frontend.Types;

type
  /// <summary>
  ///   Sorts the ambient surfaces by their sort, smallest first. The original uses qsort, which is not stable:
  ///   since every surface gets its own offset (tr.sortOffset) two surfaces have the same sort only when the
  ///   offset is lost in the precision of a large sort; there this sort keeps the order they were added in, where
  ///   qsort may not
  /// </summary>
  TD3DrawSurfSorter = class sealed
  public
    /// <summary>R_SortDrawSurfs, stable</summary>
    class function Sort(const ASurfaces: TArray<TD3DrawSurf>): TArray<TD3DrawSurf>; static;
  end;

implementation

uses
  System.Generics.Defaults, System.Generics.Collections;

{ TD3DrawSurfSorter }

class function TD3DrawSurfSorter.Sort(const ASurfaces: TArray<TD3DrawSurf>): TArray<TD3DrawSurf>;
var
  LOrder: TArray<Integer>;
  LIndex: Integer;
  LSurfaces: TArray<TD3DrawSurf>;
begin
  LSurfaces := ASurfaces;
  SetLength(LOrder, Length(LSurfaces));
  for LIndex := 0 to High(LOrder) do
    LOrder[LIndex] := LIndex;
  TArray.Sort<Integer>(LOrder, TComparer<Integer>.Construct(
    function(const ALeft, ARight: Integer): Integer
    begin
      if LSurfaces[ALeft].Sort < LSurfaces[ARight].Sort then
        Result := -1
      else if LSurfaces[ALeft].Sort > LSurfaces[ARight].Sort then
        Result := 1
      // the order they were added in
      else if ALeft < ARight then
        Result := -1
      else if ALeft > ARight then
        Result := 1
      else
        Result := 0;
    end));
  SetLength(Result, Length(LOrder));
  for LIndex := 0 to High(LOrder) do
    Result[LIndex] := LSurfaces[LOrder[LIndex]];
end;

end.
