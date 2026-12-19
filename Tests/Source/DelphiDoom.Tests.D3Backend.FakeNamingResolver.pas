{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of the Doom 3 backend - the images named as asked         }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.D3Backend.FakeNamingResolver;

{$I DelphiDoom.D3Backend.inc}

interface

uses
  System.Classes,
  DelphiDoom.Decl.Material.Types,
  DelphiDoom.D3Backend.Image.Intf,
  DelphiDoom.D3Backend.ImageResolver.Intf;

type
  /// <summary>
  ///   ID3BackendImageResolver for the tests: every image it is asked for is an image with the name of the reference,
  ///   ':cube' added for a cube map and ':clamp' for a clamped one; the names asked are kept in order
  /// </summary>
  TTestD3BackendNamingResolver = class(TInterfacedObject, ID3BackendImageResolver)
  strict private
    FAsked: TStringList;
  public
    /// <summary>No name asked</summary>
    constructor Create;
    destructor Destroy; override;
    /// <summary>An image named as the reference</summary>
    function ResolveImage(const AImage: TMaterialImageReference): ID3BackendImage;
    /// <summary>The names asked, in order</summary>
    property Asked: TStringList read FAsked;
  end;

implementation

type
  /// <summary>An image that only has a name</summary>
  TTestD3BackendNamedImage = class(TInterfacedObject, ID3BackendImage)
  strict private
    FName: AnsiString;
  public
    constructor Create(const AName: AnsiString);
    procedure Bind;
    function Name: AnsiString;
  end;

{ TTestD3BackendNamedImage }

constructor TTestD3BackendNamedImage.Create(const AName: AnsiString);
begin
  inherited Create;
  FName := AName;
end;

procedure TTestD3BackendNamedImage.Bind;
begin
end;

function TTestD3BackendNamedImage.Name: AnsiString;
begin
  Result := FName;
end;

{ TTestD3BackendNamingResolver }

constructor TTestD3BackendNamingResolver.Create;
begin
  inherited Create;
  FAsked := TStringList.Create;
end;

destructor TTestD3BackendNamingResolver.Destroy;
begin
  FAsked.Free;
  inherited Destroy;
end;

function TTestD3BackendNamingResolver.ResolveImage(const AImage: TMaterialImageReference): ID3BackendImage;
var
  LName: AnsiString;
begin
  LName := AImage.Name;
  if AImage.CubeMap <> TMaterialCubeMap.Flat2D then
    LName := LName + ':cube';
  if AImage.RepeatMode = TMaterialTextureRepeat.Clamp then
    LName := LName + ':clamp';
  FAsked.Add(string(LName));
  Result := TTestD3BackendNamedImage.Create(LName);
end;

end.
