{******************************************************************************}
{                                                                              }
{  DelphiDoom: fake background track of the tests of the Quake III sound       }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.Tests.Audio.Q3.MusicFake;
{$I DelphiDoom.Tests.inc}

interface

uses
  DelphiDoom.Audio.Q3.Intf;

type
  /// <summary>A background track that writes down what it is asked</summary>
  TQ3FakeMusic = class(TInterfacedObject, IQ3BackgroundMusic)
  strict private
    FCalls: string;
  public
    /// <inheritdoc/>
    procedure Start(const AIntro, ALoop: string);
    /// <inheritdoc/>
    procedure ClearLoop;
    /// <inheritdoc/>
    procedure Stop;
    /// <inheritdoc/>
    procedure Update;
    /// <inheritdoc/>
    function IsPlaying: Boolean;
    /// <summary>The calls so far, each closed by a semicolon</summary>
    property Calls: string read FCalls;
  end;

implementation

uses
  System.SysUtils;

{ TQ3FakeMusic }

procedure TQ3FakeMusic.Start(const AIntro, ALoop: string);
begin
  FCalls := FCalls + Format('start %s %s;', [AIntro, ALoop]);
end;

procedure TQ3FakeMusic.ClearLoop;
begin
  FCalls := FCalls + 'clearloop;';
end;

procedure TQ3FakeMusic.Stop;
begin
  FCalls := FCalls + 'stop;';
end;

procedure TQ3FakeMusic.Update;
begin
  FCalls := FCalls + 'update;';
end;

function TQ3FakeMusic.IsPlaying: Boolean;
begin
  Result := False;
end;

end.
