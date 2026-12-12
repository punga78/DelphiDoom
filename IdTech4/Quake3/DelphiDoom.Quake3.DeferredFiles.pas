{******************************************************************************}
{                                                                              }
{  DelphiDoom: Quake III program - the files of a console made before them    }
{                                                                              }
{  The console of the server runs the "set" lines that say where the game is,  }
{  so it exists before the file system that "exec" reads from.                 }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Quake3.DeferredFiles;
{$I DelphiDoom.Quake3.inc}

interface

uses
  DelphiDoom.Console.Q3.Intf;

type
  /// <summary>IQ3FileSystem that finds nothing until it is connected to the real one</summary>
  TQ3DeferredFiles = class(TInterfacedObject, IQ3FileSystem)
  strict private
    FTarget: IQ3FileSystem;
  public
    /// <summary>From now on the files are those of ATarget</summary>
    procedure Connect(const ATarget: IQ3FileSystem);
    /// <inheritdoc/>
    function TryReadFile(const AName: AnsiString; out AText: AnsiString): Boolean;
  end;

implementation

{ TQ3DeferredFiles }

procedure TQ3DeferredFiles.Connect(const ATarget: IQ3FileSystem);
begin
  FTarget := ATarget;
end;

function TQ3DeferredFiles.TryReadFile(const AName: AnsiString; out AText: AnsiString): Boolean;
begin
  AText := '';
  Result := Assigned(FTarget) and FTarget.TryReadFile(AName, AText);
end;

end.
