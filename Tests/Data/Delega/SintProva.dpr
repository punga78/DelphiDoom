program SintProva;

{$APPTYPE CONSOLE}

uses
  SintDelega in 'SintDelega.pas',
  SintChiamante in 'SintChiamante.pas',
  SintSecondo in 'SintSecondo.pas',
  SintOmonimo in 'SintOmonimo.pas';

begin
  RunCaller;
  RunSecond;
  RunHomonym;
  Writeln(s_total);
end.
