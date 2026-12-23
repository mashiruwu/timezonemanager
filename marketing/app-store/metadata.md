# App Store text, version 1.2

Paste each block into App Store Connect for its language. Subtitles stay under 30 characters, keywords under 100.

## English (U.S.)

**Name:** Timezone Easy: World Clock

**Subtitle:** Local time for your people

**Keywords:** time zone,meeting planner,timezone converter,remote team,utc,gmt,friends,travel,widget,global,cities

**What's New**

```
A fresh new look, and widgets!
• Cleaner cards: see who's working or sleeping at a glance
• Plan: slide up to 48 hours ahead
• Best meeting time now shows who's in and who's asleep
• New onboarding with sample people to try it out
• Now in Portuguese and Spanish
• Home and Lock Screen widgets
• Weekends now show as days off
• Bug fixes
```

**Description**

```
Know what time it is for the people you talk to, before you message or call.

Timezone Easy shows your friends, family, clients and teammates with their local time and whether it's a good moment to reach them: working, free time, early morning or sleeping.

PLAN WITHOUT THE MATH
Slide forward up to 48 hours to see everyone's time later, or let the app find the best meeting time inside everyone's working hours. Share it in one tap.

ON YOUR HOME SCREEN
Widgets for the Home and Lock Screen show your people's time and status without opening the app.

MADE FOR PEOPLE, NOT JUST CITIES
Add a city in seconds. With Pro, give it a name and emoji, so you see "Ana", not "São Paulo".

PRO, ONE PURCHASE
• Unlimited people and places (free keeps up to 5)
• Names, emoji and groups like Work or Family
• Live availability: "Working · 3h left"
• Start-of-work alerts
• Hints for big dates like Christmas and New Year
One purchase, yours forever. No subscription.
```

## Portuguese (Brazil)

**Name:** Timezone Easy: Relógio Mundial

**Subtitle:** A hora certa da sua turma

**Keywords:** fuso horário,reunião,conversor de fuso,equipe remota,utc,gmt,viagem,widget,amigos,cidades,horas

**What's New**

```
Visual novo e widgets!
• Cards mais limpos: veja quem está trabalhando ou dormindo num relance
• Planejar: arraste até 48 horas à frente
• O melhor horário agora mostra quem pode e quem está dormindo
• Novo onboarding com pessoas de exemplo para testar
• Agora em português e espanhol
• Widgets na tela inicial e na tela bloqueada
• Fim de semana agora aparece como folga
• Correções
```

**Description**

```
Saiba que horas são para as pessoas com quem você fala, antes de mandar mensagem ou ligar.

O Timezone Easy mostra seus amigos, família, clientes e colegas com a hora local e se é um bom momento para chamar: trabalhando, tempo livre, madrugada ou dormindo.

PLANEJE SEM FAZER CONTA
Arraste até 48 horas à frente para ver o horário de todos mais tarde, ou deixe o app encontrar o melhor horário de reunião dentro do expediente de todo mundo. Compartilhe com um toque.

NA SUA TELA INICIAL
Widgets na tela inicial e na tela bloqueada mostram a hora e o status da sua turma sem abrir o app.

FEITO PARA PESSOAS, NÃO SÓ CIDADES
Adicione uma cidade em segundos. Com o Pro, dê um nome e um emoji, e veja "Ana" em vez de "São Paulo".

PRO, UMA COMPRA SÓ
• Pessoas e lugares ilimitados (na versão grátis, até 5)
• Nomes, emoji e grupos como Trabalho ou Família
• Disponibilidade ao vivo: "Trabalhando · faltam 3h"
• Aviso de início do expediente
• Aviso de datas grandes como Natal e Ano-Novo
Uma compra, seu para sempre. Sem assinatura.
```

## Spanish (Spain and Mexico)

**Name:** Timezone Easy: Reloj Mundial

**Subtitle:** La hora local de tu gente

**Keywords:** zona horaria,reuniones,conversor de hora,equipo remoto,utc,gmt,viaje,amigos,widget,ciudades,horas

**What's New**

```
¡Nuevo diseño y widgets!
• Tarjetas más limpias: ve quién trabaja o duerme de un vistazo
• Planificar: desliza hasta 48 horas hacia adelante
• El mejor horario ahora muestra quién puede y quién duerme
• Nueva bienvenida con personas de ejemplo para probar
• Ahora en portugués y español
• Widgets en la pantalla de inicio y de bloqueo
• Los fines de semana ahora aparecen como días libres
• Correcciones
```

**Description**

```
Conoce la hora de las personas con las que hablas antes de escribir o llamar.

Timezone Easy muestra a tus amigos, familia, clientes y compañeros con su hora local y si es buen momento para contactarlos: trabajando, tiempo libre, madrugada o durmiendo.

PLANIFICA SIN HACER CUENTAS
Desliza hasta 48 horas hacia adelante para ver la hora de todos más tarde, o deja que la app encuentre el mejor horario de reunión dentro de la jornada de todos. Compártelo con un toque.

EN TU PANTALLA DE INICIO
Widgets en la pantalla de inicio y de bloqueo muestran la hora y el estado de tu gente sin abrir la app.

HECHO PARA PERSONAS, NO SOLO CIUDADES
Añade una ciudad en segundos. Con Pro, ponle nombre y emoji, y verás "Ana" en lugar de "São Paulo".

PRO, UN SOLO PAGO
• Personas y lugares ilimitados (la versión gratuita permite hasta 5)
• Nombres, emoji y grupos como Trabajo o Familia
• Disponibilidad en vivo: "Trabajando · quedan 3 h"
• Aviso de inicio de jornada
• Aviso de fechas importantes como Navidad y Año Nuevo
Un solo pago, tuyo para siempre. Sin suscripción.
```

## Screenshots

iPhone 6.9" (1320 x 2868), five per language, in `screenshots/<language>/` in upload order. The app is iPhone only, so no iPad set is needed.

To redo them after a design change:

1. Build Debug for the simulator.
2. `./capture.sh <iPhone 17 Pro Max simulator> <path to timezonemanager.app> <photos dir>` (uses the Debug-only launch arguments `-screenshotTime`, `-screenshotScene` and `-screenshotSamples`; ads are off in that mode).
3. `./compose.sh <photos dir> screenshots`
