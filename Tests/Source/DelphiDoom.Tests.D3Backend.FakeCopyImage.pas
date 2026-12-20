{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 backend - an image that receives copies     }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Backend.FakeCopyImage;

{$I DelphiDoom.D3Backend.inc}

interface

uses
  System.Classes,
  System.SysUtils,
  DelphiDoom.D3Backend.Image.Intf,
  DelphiDoom.D3Backend.CopyImage.Intf;

type
  /// <summary>
  ///   ID3BackendCopyImage for the tests: every call is a line of Calls (BIND, COPY x y w h oversized lowres, SCRATCH
  ///   cols rows bytes); the upload size is the one given
  /// </summary>
  TTestD3BackendCopyImage = class(TInterfacedObject, ID3BackendImage, ID3BackendCopyImage)
  strict private
    FName: AnsiString;
    FCalls: TStringList;
    FUploadWidth: Integer;
    FUploadHeight: Integer;
  public
    /// <summary>An image of the name with the upload size</summary>
    constructor Create(const AName: AnsiString; const AUploadWidth, AUploadHeight: Integer);
    destructor Destroy; override;
    /// <summary>BIND</summary>
    procedure Bind;
    /// <summary>The name</summary>
    function Name: AnsiString;
    /// <summary>COPY x y w h oversized lowres</summary>
    procedure CopyFramebuffer(const AX, AY, AImageWidth, AImageHeight: Integer; const AUseOversizedBuffer,
      ALowResFullscreenFx: Boolean);
    /// <summary>SCRATCH cols rows bytes</summary>
    procedure UploadScratch(const APixels: TBytes; const ACols, ARows: Integer);
    /// <summary>The upload width given</summary>
    function GetUploadWidth: Integer;
    /// <summary>The upload height given</summary>
    function GetUploadHeight: Integer;
    /// <summary>The calls, in order</summary>
    property Calls: TStringList read FCalls;
  end;

implementation

{ TTestD3BackendCopyImage }

constructor TTestD3BackendCopyImage.Create(const AName: AnsiString; const AUploadWidth, AUploadHeight: Integer);
begin
  inherited Create;
  FName := AName;
  FCalls := TStringList.Create;
  FUploadWidth := AUploadWidth;
  FUploadHeight := AUploadHeight;
end;

destructor TTestD3BackendCopyImage.Destroy;
begin
  FCalls.Free;
  inherited Destroy;
end;

procedure TTestD3BackendCopyImage.Bind;
begin
  FCalls.Add('BIND');
end;

function TTestD3BackendCopyImage.Name: AnsiString;
begin
  Result := FName;
end;

procedure TTestD3BackendCopyImage.CopyFramebuffer(const AX, AY, AImageWidth, AImageHeight: Integer;
  const AUseOversizedBuffer, ALowResFullscreenFx: Boolean);
begin
  FCalls.Add(Format('COPY %d %d %d %d %d %d', [AX, AY, AImageWidth, AImageHeight, Ord(AUseOversizedBuffer),
    Ord(ALowResFullscreenFx)]));
end;

procedure TTestD3BackendCopyImage.UploadScratch(const APixels: TBytes; const ACols, ARows: Integer);
begin
  FCalls.Add(Format('SCRATCH %d %d %d', [ACols, ARows, Length(APixels)]));
end;

function TTestD3BackendCopyImage.GetUploadWidth: Integer;
begin
  Result := FUploadWidth;
end;

function TTestD3BackendCopyImage.GetUploadHeight: Integer;
begin
  Result := FUploadHeight;
end;

end.
