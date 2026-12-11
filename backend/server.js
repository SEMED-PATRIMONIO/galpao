const express = require('express');
const cors = require('cors');
const fs = require('fs');
const path = require('path');
const uploadDir = path.join(__dirname, 'uploads', 'notas_fiscais');

if (!fs.existsSync(uploadDir)) {
    fs.mkdirSync(uploadDir, { recursive: true });
    console.log('✅ Pasta de uploads verificada/criada com sucesso!');
}
const app = express();

app.use(cors());
app.use(express.json());

// Importações de Rotas
const authRoutes = require('./auth/auth.routes');
const apiRoutes = require('./routes/api.routes');
const contratadosRoutes = require('./routes/contratados.routes'); 
// 1. Rotas da API
app.use('/auth', authRoutes); 
app.use('/', apiRoutes);
// Módulo independente: bens contratados, sem interferir nas rotas existentes.
app.use('/api/contratados', contratadosRoutes);      

// 2. Servir Arquivos Estáticos
const frontendPath = path.join(__dirname, '..', 'frontend');
app.use(express.static(frontendPath));

// 3. Rota de captura (Substituição da linha 23 que causou o erro)
// Usar app.use sem caminho definido funciona como um "catch-all" seguro
app.use((req, res) => {
    res.sendFile(path.join(frontendPath, 'index.html'));
});

const PORT = process.env.PORT || 3000;
app.listen(PORT, () => {
    console.log(`Servidor rodando na porta ${PORT}`);
});