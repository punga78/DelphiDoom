{******************************************************************************}
{                                                                              }
{  DelphiDoom: xcom basescape library - the filter of the rows of the          }
{  transfers (a comfort that OpenXcom does not have, issue 213)                }
{                                                                              }
{  Licensed under the GNU General Public License, version 3 or later           }
{                                                                              }
{******************************************************************************}
// stile-ok: S03 the Games\Xcom libraries have no shared include file
unit DelphiDoom.XcomBasescape.TransferFilter;

interface

type
  /// <summary>
  ///   Which rows of the transfers are shown, on top of the category: all of them (the screen of OpenXcom), only
  ///   what the destination does not have at all, or only what has been chosen to be sent
  /// </summary>
  TXcomTransferFilter = class
  public
    type
      TMode = (fmAll, fmMissingThere, fmChosen);
  strict private
    FMode: TMode;
  public
    /// <summary>Goes to the next filter, after the last one back to all the rows</summary>
    procedure Next;
    /// <summary>True when a row with this amount at the destination and this chosen amount is shown</summary>
    function Accepts(AQuantityThere, AChosen: Integer): Boolean;
    /// <summary>What to add to the title of the screen; empty when all the rows are shown</summary>
    function Caption: string;
    /// <summary>The filter now; all the rows at the start</summary>
    property Mode: TMode read FMode;
  end;

implementation

const
  CAPTIONS: array[TXcomTransferFilter.TMode] of string = ('', 'NEW THERE', 'CHOSEN');

{ TXcomTransferFilter }

procedure TXcomTransferFilter.Next;
begin
  if FMode = High(TMode) then
    FMode := Low(TMode)
  else
    FMode := Succ(FMode);
end;

function TXcomTransferFilter.Accepts(AQuantityThere, AChosen: Integer): Boolean;
begin
  case FMode of
    fmMissingThere:
      // what is being sent stays in sight, so the arrows can still take it back
      Result := (AQuantityThere = 0) or (AChosen > 0);
    fmChosen:
      Result := AChosen > 0;
  else
    Result := True;
  end;
end;

function TXcomTransferFilter.Caption: string;
begin
  Result := CAPTIONS[FMode];
end;

end.
