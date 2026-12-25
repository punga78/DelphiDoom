{******************************************************************************}
{                                                                              }
{  DelphiDoom: tests of Speed - fake OpenGL functions under the call recorder  }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Speed.FakeGl;

{$I DelphiDoom.Tests.inc}

interface

uses
  System.Classes, System.SysUtils, System.Generics.Collections,
  dglOpenGL,
  DelphiDoom.OpenGl.Recorder.Intf, DelphiDoom.OpenGl.Recorder.Installer,
  DelphiDoom.Tests.OpenGl.FakeLineRecorder;

type
  /// <summary>
  ///   The OpenGL functions that the 3D models of Speed call, as fakes of the test (no driver, no context),
  ///   with the thunks of the call recorder installed over them: every call is a line of Lines, written by
  ///   the encoder of the recorder. glGenTextures gives 1, 2, 3...; the pixels of glTexImage2D and the names of
  ///   glDeleteTextures are kept for the tests.
  /// </summary>
  TSpeedFakeGl = class
  strict private
    FRecorder: TFakeLineRecorder;
    FRecorderReference: IGlCallRecorder;
    FInstaller: TGlHookInstaller;
    function GetLines: TStringList;
  public
    class var
      /// <summary>The next name that glGenTextures gives</summary>
      NextTexture: GLuint;
      /// <summary>The first four bytes of the pixels of each glTexImage2D</summary>
      FirstPixels: TStringList;
      /// <summary>The names that glDeleteTextures received</summary>
      Deleted: TList<Cardinal>;
    /// <summary>Puts the fakes in the variables of dglOpenGL, the thunks over them, and starts the recording</summary>
    constructor Create;
    /// <summary>Takes the thunks away and puts nil back in the variables</summary>
    destructor Destroy; override;
    /// <summary>Forgets the lines recorded so far</summary>
    procedure Clear;
    /// <summary>The lines recorded, one for each call</summary>
    property Lines: TStringList read GetLines;
  end;

implementation

uses
  DelphiDoom.OpenGl.Recorder.Session, DelphiDoom.OpenGl.Recorder.Thunks;

procedure FakeGlBegin(AMode: GLenum); stdcall;
begin
end;

procedure FakeGlEnd; stdcall;
begin
end;

procedure FakeGlTexCoord2f(AU, AV: GLfloat); stdcall;
begin
end;

procedure FakeGlVertex3f(AX, AY, AZ: GLfloat); stdcall;
begin
end;

procedure FakeGlColor4f(ARed, AGreen, ABlue, AAlpha: GLfloat); stdcall;
begin
end;

procedure FakeGlPushMatrix; stdcall;
begin
end;

procedure FakeGlPopMatrix; stdcall;
begin
end;

procedure FakeGlTranslatef(AX, AY, AZ: GLfloat); stdcall;
begin
end;

procedure FakeGlRotatef(AAngle, AX, AY, AZ: GLfloat); stdcall;
begin
end;

procedure FakeGlEnable(ACap: GLenum); stdcall;
begin
end;

procedure FakeGlDisable(ACap: GLenum); stdcall;
begin
end;

procedure FakeGlBindTexture(ATarget: GLenum; ATexture: GLuint); stdcall;
begin
end;

procedure FakeGlTexParameteri(ATarget, APname: GLenum; AParam: GLint); stdcall;
begin
end;

procedure FakeGlGenTextures(AN: GLsizei; ATextures: PGLuint); stdcall;
var
  LIndex: Integer;
  LName: PGLuint;
begin
  LName := ATextures;
  for LIndex := 0 to AN - 1 do
  begin
    LName^ := TSpeedFakeGl.NextTexture;
    Inc(TSpeedFakeGl.NextTexture);
    Inc(LName);
  end;
end;

procedure FakeGlDeleteTextures(AN: GLsizei; const ATextures: PGLuint); stdcall;
var
  LIndex: Integer;
  LName: PGLuint;
begin
  LName := ATextures;
  for LIndex := 0 to AN - 1 do
  begin
    TSpeedFakeGl.Deleted.Add(LName^);
    Inc(LName);
  end;
end;

procedure FakeGlTexImage2D(ATarget: GLenum; ALevel, AInternalFormat: GLint; AWidth, AHeight: GLsizei;
  ABorder: GLint; AFormat, AType: GLenum; const APixels: PGLvoid); stdcall;
var
  LBytes: PByte;
begin
  LBytes := APixels;
  TSpeedFakeGl.FirstPixels.Add(Format('%d,%d,%d,%d', [LBytes[0], LBytes[1], LBytes[2], LBytes[3]]));
end;

{ TSpeedFakeGl }

constructor TSpeedFakeGl.Create;
begin
  inherited Create;
  NextTexture := 1;
  FirstPixels := TStringList.Create;
  Deleted := TList<Cardinal>.Create;
  glBegin := FakeGlBegin;
  glEnd := FakeGlEnd;
  glTexCoord2f := FakeGlTexCoord2f;
  glVertex3f := FakeGlVertex3f;
  glColor4f := FakeGlColor4f;
  glPushMatrix := FakeGlPushMatrix;
  glPopMatrix := FakeGlPopMatrix;
  glTranslatef := FakeGlTranslatef;
  glRotatef := FakeGlRotatef;
  glEnable := FakeGlEnable;
  glDisable := FakeGlDisable;
  glBindTexture := FakeGlBindTexture;
  glTexParameteri := FakeGlTexParameteri;
  glGenTextures := FakeGlGenTextures;
  glDeleteTextures := FakeGlDeleteTextures;
  glTexImage2D := FakeGlTexImage2D;
  FRecorder := TFakeLineRecorder.Create;
  FRecorderReference := FRecorder;
  GlSessionStart(FRecorderReference);
  FInstaller := TGlHookInstaller.Create(CreateGlHookTable);
  FInstaller.Install;
end;

destructor TSpeedFakeGl.Destroy;
begin
  FInstaller.Uninstall;
  FInstaller.Free;
  GlSessionStop;
  glBegin := nil;
  glEnd := nil;
  glTexCoord2f := nil;
  glVertex3f := nil;
  glColor4f := nil;
  glPushMatrix := nil;
  glPopMatrix := nil;
  glTranslatef := nil;
  glRotatef := nil;
  glEnable := nil;
  glDisable := nil;
  glBindTexture := nil;
  glTexParameteri := nil;
  glGenTextures := nil;
  glDeleteTextures := nil;
  glTexImage2D := nil;
  FRecorderReference := nil;
  FreeAndNil(FirstPixels);
  FreeAndNil(Deleted);
  inherited Destroy;
end;

function TSpeedFakeGl.GetLines: TStringList;
begin
  Result := FRecorder.Lines;
end;

procedure TSpeedFakeGl.Clear;
begin
  FRecorder.Lines.Clear;
end;

end.
