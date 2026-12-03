# Montserrat

Montserrat v9.000 from Google Fonts
(https://github.com/google/fonts/tree/main/ofl/montserrat), licensed under the
SIL Open Font License 1.1 (see `OFL.txt`; no Reserved Font Name).

The static weights used by the app (400 Regular, 600 SemiBold, 700 Bold,
800 ExtraBold) were instanced from `Montserrat[wght].ttf` with fontTools:

    fonttools varLib.instancer "Montserrat[wght].ttf" wght=<weight> \
      --static --update-name-table -o Montserrat-<Style>.ttf
