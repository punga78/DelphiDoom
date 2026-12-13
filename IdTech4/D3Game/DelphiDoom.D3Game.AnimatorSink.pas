{******************************************************************************}
{                                                                              }
{  DelphiDoom: Doom 3 game library - the link of an animator to its entity     }
{                                                                              }
{  Licensed under the GNU General Public License, version 2 or later           }
{                                                                              }
{******************************************************************************}
unit DelphiDoom.D3Game.AnimatorSink;

{$I DelphiDoom.D3Game.inc}

interface

uses
  DelphiDoom.Models.Anim.Types, DelphiDoom.Models.Anim.Intf, DelphiDoom.Models.Anim.Blend.Types;

type
  /// <summary>A flag of think to add or to take away</summary>
  TD3ThinkProc = reference to procedure(const AFlags: Integer);

  /// <summary>One command of a frame of an animation</summary>
  TD3FrameCommandProc = reference to procedure(const AAnim: IAnim; const AFrame: Integer;
    const ACommand: TAnimFrameCommand);

  /// <summary>
  ///   What the animator calls on its entity. It is an object of its own because the entities are not reference
  ///   counted and the animator keeps a weak reference.
  /// </summary>
  TD3AnimatorSink = class(TInterfacedObject, IAnimatorEntity, IAnimFrameCommandSink)
  strict private
    FActivate: TD3ThinkProc;
    FDeactivate: TD3ThinkProc;
    FCommand: TD3FrameCommandProc;
  public
    /// <summary>The three things the animator asks of the entity</summary>
    constructor Create(const AActivate, ADeactivate: TD3ThinkProc; const ACommand: TD3FrameCommandProc);
    /// <summary>BecomeActive</summary>
    procedure BecomeActive(const AFlags: Integer);
    /// <summary>BecomeInactive</summary>
    procedure BecomeInactive(const AFlags: Integer);
    /// <summary>A command of a frame</summary>
    procedure CallFrameCommand(const AAnim: IAnim; const AFrame: Integer; const ACommand: TAnimFrameCommand);
  end;

implementation

constructor TD3AnimatorSink.Create(const AActivate, ADeactivate: TD3ThinkProc; const ACommand: TD3FrameCommandProc);
begin
  inherited Create;
  FActivate := AActivate;
  FDeactivate := ADeactivate;
  FCommand := ACommand;
end;

procedure TD3AnimatorSink.BecomeActive(const AFlags: Integer);
begin
  FActivate(AFlags);
end;

procedure TD3AnimatorSink.BecomeInactive(const AFlags: Integer);
begin
  FDeactivate(AFlags);
end;

procedure TD3AnimatorSink.CallFrameCommand(const AAnim: IAnim; const AFrame: Integer;
  const ACommand: TAnimFrameCommand);
begin
  FCommand(AAnim, AFrame, ACommand);
end;

end.
