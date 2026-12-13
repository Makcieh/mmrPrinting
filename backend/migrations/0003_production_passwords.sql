-- Production salted PBKDF2-SHA256 password hashes (100k iterations, demo password: mmrprint2026)
UPDATE users SET password_hash = 'pbkdf2$43ea635a34077de8540a2e0976777cc7$62fb19a95235af875a9d1c09142d78ad3d3fe5ffdac8c0b30f9059e0732babcc' WHERE id = 'usr_michael' AND password_hash = 'demo';
UPDATE users SET password_hash = 'pbkdf2$6c79f7ead2b5c2cbe5b39c485183af3e$ae6e0d24ad004ad45343e57d5849ffd9e808c08d72b4c4282ba9c14ead7f6a2b' WHERE id = 'usr_carla' AND password_hash = 'demo';
UPDATE users SET password_hash = 'pbkdf2$21168ce42968cef17d595ec8b5f0b60c$013a69dbb6c047937e18ce2a4b876515ebc69491289063fda782bfce987c52d6' WHERE id = 'usr_joshua' AND password_hash = 'demo';
UPDATE users SET password_hash = 'pbkdf2$473c9216099c125f6eb1ab376f0092cf$bba57ece73e5bb77c6fc7c4e420a5ebdad451522d1780d7e820cb572a62c158d' WHERE id = 'usr_admin' AND password_hash = 'demo';
