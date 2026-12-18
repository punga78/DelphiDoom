{******************************************************************************}
{                                                                              }
{  DelphiDoom: Quake III renderer without OpenGL - the files of the renderer   }
{  as the text source of the skin registry                                     }
{                                                                              }
{  Written for the repository (licence GPL v2 or later).                       }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Q3Render.Files.TextSource;
{$I DelphiDoom.Q3Render.inc}

interface

uses
  System.SysUtils, DelphiDoom.Models.Q3Player.Intf,
  DelphiDoom.Models.Q3TextSource.Intf, DelphiDoom.Q3Render.Intf;

type
  /// <summary>ri.FS_ReadFile of a .skin file: the text of a file of the renderer</summary>
  TQ3RenderTextSource = class(TInterfacedObject, IQ3TextSource)
  strict private
    FFiles: IQ3RenderFiles;
  public
    /// <summary>A text source over the files of the renderer</summary>
    constructor Create(const AFiles: IQ3RenderFiles);
    /// <summary>The bytes of the file as text; empty if the file does not exist</summary>
    function ReadText(const AFileName: string): AnsiString;
  end;

implementation

constructor TQ3RenderTextSource.Create(const AFiles: IQ3RenderFiles);
begin
  inherited Create;
  if not Assigned(AFiles) then
    raise EArgumentNilException.Create('AFiles');
  FFiles := AFiles;
end;

function TQ3RenderTextSource.ReadText(const AFileName: string): AnsiString;
var
  LData: TBytes;
begin
  Result := '';
  if FFiles.ReadFile(AnsiString(AFileName), LData) and (Length(LData) > 0) then
    SetString(Result, PAnsiChar(@LData[0]), Length(LData));
end;

end.
