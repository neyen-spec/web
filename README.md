# Trivia de comida

Trivia de **2 opciones** para decidir **entre todos qué vamos a cenar**.

## Cómo se juega en grupo
1. Al abrir el enlace, cada uno crea su usuario y elige un personaje.
2. Una persona (el anfitrión) elige **cuántos van a jugar** y pulsa **Crear una mesa nueva**. Sale un código de 4 letras.
3. Los demás **abren el enlace** y entran solos a la mesa (o escriben el código y pulsan **Unirme**).
4. **La trivia empieza sola cuando están todos.** Si alguien no llega, el anfitrión puede pulsar
   **Empezar sin esperar**. Después ya no puede entrar nadie más.
5. Son **4 rondas**. Cada uno vota desde su teléfono y **la trivia espera a que voten todos**.
   En cada ronda pasa la opción con **más votos** (si hay empate, sigue la que ya estaba):
   Sushi del Gohan vs Barros Luco del Mariet → la ganadora vs Completo de la Central
   → vs Milanesa con puré → vs Empanadas de queso y pino.
6. **Lámina 5:** "Y hoy comeremos…" con redoble de tambores (3 segundos) y después la comida
   que votaron todos, con lo que ganó en cada ronda. El resultado se guarda en Supabase.

También se puede **jugar solo** con el botón "Jugar solo".

## Archivos
- `index.html`: la web (HTML, CSS y JavaScript, sin instalar nada). Aquí están las cenas y las preguntas.
- `config.js`: aquí van la URL y la clave pública de Supabase.
- `supabase/schema.sql`: crea las tablas `salas`, `participantes`, `votos` y `resultados`, y sus reglas de seguridad.

Si `config.js` está vacío, solo se puede jugar solo y no se guarda nada.

## Regla de trabajo
Toda actualización de la página pasa por GitHub: se cambian los archivos, se suben al
repositorio y Vercel publica la web sola desde ahí.

---

## Cómo publicarla

### 1. Supabase: la base de datos
1. Entra en https://supabase.com y crea un proyecto nuevo (**New project**).
2. Ve a **SQL Editor → New query**, pega todo `supabase/schema.sql` y pulsa **Run**.
3. Comprueba en **Table Editor** que existen las tablas `salas`, `participantes`, `votos` y `resultados`.
4. En **Project Settings → API** copia la **Project URL** y la clave **anon public**
   (¡nunca la `service_role`!) y pégalas en `config.js`.

### 2. GitHub: el código
El repositorio `trivia-comida` guarda todos los archivos. Cada cambio se sube aquí.

### 3. Vercel: publicar la web
1. En https://vercel.com/new pulsa **Import** junto al repositorio `trivia-comida`.
2. En **Framework Preset** deja **Other** y pulsa **Deploy**.
3. Desde entonces, cada cambio subido a GitHub se publica solo.

---

## Cambiar cenas o preguntas
En `index.html`:
- `CENAS`: cada cena con su nombre y una frase.
- `PREGUNTAS`: cada pregunta con sus 2 opciones y la lista de cenas que suma cada opción.

Si añades una cena nueva, añádela también a la lista `cena in (...)` de `supabase/schema.sql`
y ejecuta ese cambio en Supabase.

## Seguridad
La clave *anon* es pública por diseño; lo que protege los datos son las reglas (RLS) del SQL:
la web puede crear mesas, unirse antes de empezar, votar una sola vez por pregunta y guardar
resultados. No puede borrar ni cambiar votos.

Es un juego entre amigos sin cuentas de usuario: alguien con conocimientos técnicos y el código
de la mesa podría votar por otro participante.

## Si alguien se va a mitad de partida
La trivia espera a todos los que estaban al empezar. Si alguien cierra la web, puede volver a
abrir el mismo enlace en el mismo teléfono y seguirá en la mesa. Si no puede volver, hay que crear
una mesa nueva.
