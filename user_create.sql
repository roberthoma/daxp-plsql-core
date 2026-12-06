-- 1. Tworzenie użytkownika z hasłem
CREATE USER DAXP IDENTIFIED BY rh123;

-- 2. Przyznanie podstawowych uprawnień (połączenie i tworzenie obiektów)
GRANT CONNECT, RESOURCE TO DAXP;

-- 3. Przyznanie nieograniczonej przestrzeni na dane w domyślnej przestrzeni (Tablespace)
GRANT UNLIMITED TABLESPACE TO DAXP;