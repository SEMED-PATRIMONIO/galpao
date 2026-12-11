const express = require('express');
const router = express.Router();
const db = require('../db');
const { verificarToken, verificarPerfil } = require('../auth/auth.middleware');

router.use(verificarToken, verificarPerfil(['admin', 'estoque', 'super']));

async function validarLocalSetor(local_id, setor_id) {
    const r = await db.query(
        'SELECT 1 FROM setores WHERE id = $1 AND local_id = $2',
        [setor_id, local_id]
    );
    return r.rowCount > 0;
}

router.get('/opcoes', async (req, res) => {
    try {
        const [locais, setores] = await Promise.all([
            db.query('SELECT id, nome FROM locais ORDER BY nome'),
            db.query('SELECT id, nome, local_id FROM setores ORDER BY nome')
        ]);
        res.json({ locais: locais.rows, setores: setores.rows });
    } catch (err) {
        res.status(500).json({ error: 'Não foi possível carregar locais e setores.' });
    }
});

router.get('/', async (req, res) => {
    try {
        const { busca = '', produto = '', local_id = '', setor_id = '' } = req.query;
        const result = await db.query(`
            SELECT bc.id, bc.codigo, bc.produto, bc.local_id, l.nome AS local_nome,
                   bc.setor_id, s.nome AS setor_nome
            FROM bens_contratados bc
            JOIN locais l ON l.id = bc.local_id
            JOIN setores s ON s.id = bc.setor_id
            WHERE ($1 = '' OR bc.codigo ILIKE '%' || $1 || '%')
              AND ($2 = '' OR bc.produto = $2)
              AND ($3 = '' OR bc.local_id = $3::integer)
              AND ($4 = '' OR bc.setor_id = $4::integer)
            ORDER BY bc.produto, bc.codigo
        `, [String(busca), String(produto), String(local_id), String(setor_id)]);
        res.json(result.rows);
    } catch (err) {
        res.status(500).json({ error: 'Não foi possível listar os bens contratados.' });
    }
});

router.post('/', async (req, res) => {
    const { codigo, produto, local_id, setor_id } = req.body;
    const cod = String(codigo || '').trim();
    if (!cod || !['CPU', 'MONITOR'].includes(produto) || !local_id || !setor_id) {
        return res.status(400).json({ error: 'Informe código, produto, local e setor.' });
    }
    try {
        if (!(await validarLocalSetor(local_id, setor_id))) {
            return res.status(400).json({ error: 'O setor selecionado não pertence ao local informado.' });
        }
        const result = await db.query(
            `INSERT INTO bens_contratados (codigo, produto, local_id, setor_id)
             VALUES ($1, $2, $3, $4)
             RETURNING id, codigo, produto, local_id, setor_id`,
            [cod, produto, local_id, setor_id]
        );
        res.status(201).json(result.rows[0]);
    } catch (err) {
        if (err.code === '23505') return res.status(409).json({ error: 'Já existe um bem contratado com este código.' });
        res.status(500).json({ error: 'Não foi possível cadastrar o bem contratado.' });
    }
});

router.put('/:id', async (req, res) => {
    const { codigo, produto, local_id, setor_id } = req.body;
    const cod = String(codigo || '').trim();
    if (!cod || !['CPU', 'MONITOR'].includes(produto) || !local_id || !setor_id) {
        return res.status(400).json({ error: 'Informe código, produto, local e setor.' });
    }
    try {
        if (!(await validarLocalSetor(local_id, setor_id))) {
            return res.status(400).json({ error: 'O setor selecionado não pertence ao local informado.' });
        }
        const result = await db.query(
            `UPDATE bens_contratados
             SET codigo = $1, produto = $2, local_id = $3, setor_id = $4
             WHERE id = $5
             RETURNING id, codigo, produto, local_id, setor_id`,
            [cod, produto, local_id, setor_id, req.params.id]
        );
        if (!result.rowCount) return res.status(404).json({ error: 'Bem contratado não encontrado.' });
        res.json(result.rows[0]);
    } catch (err) {
        if (err.code === '23505') return res.status(409).json({ error: 'Já existe um bem contratado com este código.' });
        res.status(500).json({ error: 'Não foi possível atualizar o bem contratado.' });
    }
});

router.delete('/:id', async (req, res) => {
    try {
        const result = await db.query('DELETE FROM bens_contratados WHERE id = $1', [req.params.id]);
        if (!result.rowCount) return res.status(404).json({ error: 'Bem contratado não encontrado.' });
        res.json({ success: true });
    } catch (err) {
        res.status(500).json({ error: 'Não foi possível excluir o bem contratado.' });
    }
});

module.exports = router;
