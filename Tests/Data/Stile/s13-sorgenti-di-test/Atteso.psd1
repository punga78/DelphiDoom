@{
  # solo il sorgente fuori da Tests\ viene segnalato
  Uscita = 1
  Regole = @('S13')
  Contiene = @('U.pas(18) S13 ', 'U.pas(20) S13 ', 'U.pas(21) S13 ', 'U.pas(22) S13 ')
  NonContiene = @('Tests\Source\U.pas(')
  Conta = @{ S13 = 4 }
}
