{******************************************************************************}
{                                                                              }
{  DelphiDoom: video library - the size limiter                                 }
{  Copyright (C) 2004-2022 by Jim Valavanis (original DelphiDoom)              }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Video.SizeLimiter;

interface

uses
  DelphiDoom.Video.Intf;

type
  TSizeLimiter = class(TInterfacedObject, ISizeLimiter)
  private
    FMetrics: IDisplayMetrics;
  public
    /// <summary>Creates the limiter on AMetrics, which gives the size of the main screen of the computer; the reference is not checked.</summary>
    constructor Create(const AMetrics: IDisplayMetrics);
    /// <summary>Reduces AWidth and AHeight to the width and height of the desktop when they are bigger. Returns True when at least one of them was reduced.</summary>
    function Limit(var AWidth, AHeight: Integer): Boolean;
  end;

implementation

{ TSizeLimiter }

constructor TSizeLimiter.Create(const AMetrics: IDisplayMetrics);
begin
  inherited Create;
  FMetrics := AMetrics;
end;

function TSizeLimiter.Limit(var AWidth, AHeight: Integer): Boolean;
begin
  Result := False;
  if AWidth > FMetrics.Width then
  begin
    AWidth := FMetrics.Width;
    Result := True;
  end;
  if AHeight > FMetrics.Height then
  begin
    AHeight := FMetrics.Height;
    Result := True;
  end;
end;

end.
