{******************************************************************************}
{                                                                              }
{  DelphiDoom: Quake III host library - the redirection of the console         }
{                                                                              }
{  Based on the Quake III Arena GPL Source Code (id Software): Com_BeginRedirect}
{  Com_EndRedirect and the redirected branch of Com_Printf (common.c).         }
{  Copyright (C) 1999-2005 Id Software, Inc. This unit is derived from the     }
{  Quake III Arena source code and is therefore available under the GNU        }
{  General Public License, version 2 or (at your option) any later version.    }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Q3Host.PrintRedirect;
{$I DelphiDoom.Q3Host.inc}

interface

uses
  System.SysUtils, DelphiDoom.Q3Host.PrintRedirect.Intf;

type
  /// <summary>
  ///   The buffer of an "rcon" answer. As in the C a text longer than the whole buffer is cut, and a text that does
  ///   not fit flushes what is there first, even when there is nothing
  /// </summary>
  TQ3PrintRedirect = class(TInterfacedObject, IQ3PrintRedirect)
  strict private
    FBuffer: AnsiString;
    FCapacity: Integer;
    FFlush: TProc<AnsiString>;
  public
    /// <summary>IQ3PrintRedirect.Start; EArgumentNilException without AFlush</summary>
    procedure Start(ACapacity: Integer; const AFlush: TProc<AnsiString>);
    /// <summary>IQ3PrintRedirect.Stop; nothing when no redirection runs</summary>
    procedure Stop;
    /// <summary>IQ3PrintRedirect.Capture</summary>
    function Capture(const AText: AnsiString): Boolean;
  end;

implementation

procedure TQ3PrintRedirect.Start(ACapacity: Integer; const AFlush: TProc<AnsiString>);
begin
  if not Assigned(AFlush) then
    raise EArgumentNilException.Create('AFlush');
  FBuffer := '';
  FCapacity := ACapacity;
  FFlush := AFlush;
end;

procedure TQ3PrintRedirect.Stop;
var
  LFlush: TProc<AnsiString>;
begin
  if not Assigned(FFlush) then
    Exit;
  // off before the flush, which may print
  LFlush := FFlush;
  FFlush := nil;
  LFlush(FBuffer);
  FBuffer := '';
end;

function TQ3PrintRedirect.Capture(const AText: AnsiString): Boolean;
var
  LFlush: TProc<AnsiString>;
begin
  Result := Assigned(FFlush);
  if not Result then
    Exit;
  if Length(AText) + Length(FBuffer) > FCapacity - 1 then
  begin
    // what the flush prints goes to the console
    LFlush := FFlush;
    FFlush := nil;
    try
      LFlush(FBuffer);
    finally
      FFlush := LFlush;
    end;
    FBuffer := '';
  end;
  // Q_strcat: what is over the size of the buffer is lost
  FBuffer := Copy(FBuffer + AText, 1, FCapacity - 1);
end;

end.
