# Forja em Flutter — Etapa 2 (interface do PWA)

## Antes de copiar: proteja as suas mudanças

Este zip foi feito a partir da Etapa 1 **que eu entreguei**. Ele não contém os
ajustes que você fez aí. Faça um commit (ou uma cópia da pasta) antes. Se quiser
manter os seus ajustes, me mande os arquivos que você mudou para eu juntar.

## Instalar (na pasta do projeto)

1. Apague as pastas `lib` e `test` e copie `lib`, `test` e `shaders` deste zip.
2. No `pubspec.yaml`, dentro da seção `flutter:` que já existe, acrescente
   (com dois espaços antes de `shaders:`):

       flutter:
         uses-material-design: true
         shaders:
           - shaders/forja_bg.frag

3. Pacotes (os mesmos de antes): `flutter pub add material_ui sqflite`
4. Não mexa em `android/`.
5. Os testes importam `package:forja/...`; ajuste se o `name:` do pubspec for outro.

## Testar

    flutter analyze
    flutter test
    flutter run

O fundo animado e o desempenho só dá para julgar no celular; use
`flutter run --release` para sentir a fluidez real. Se o shader não carregar,
o app usa um degradê parado e escreve "Fundo sem shader" no console.

## O que conferir no celular

1. Abertura com a bigorna (toque pula).
2. Início: cartão do próximo treino, ritmo da semana, divisão semanal.
3. Treino: digitar carga e reps, marcar série, descanso, trocar, máquina ocupada.
4. Finalizar: revelação do rank e esforço de 1 a 10.
5. Ajustes: animações Reduzida / Normal / Intensa e as 4 cores.

## Ainda diferente do PWA

- Evolução: continua por exercício; falta o painel "Seu treino em dados".
- Editar ficha e Trocar: só receberam as cores novas.
- Biblioteca: sem criar exercício próprio.
- Falta manter a tela ligada durante o treino e importar o histórico do PWA.
