const express = require('express');
const router = express.Router();
const db = require('../db');
const { verificarToken, verificarPerfil } = require('../auth/auth.middleware');

router.use(verificarToken, verificarPerfil(['dti']));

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
        const { busca = '', produto = '', local_id = '', setor_id = '', tipo_equipamento = '' } = req.query;
        const result = await db.query(`
            SELECT bc.id, bc.codigo, bc.produto, bc.tipo_equipamento, bc.local_id, l.nome AS local_nome,
                   bc.setor_id, s.nome AS setor_nome, COALESCE(bc.ativo, TRUE) AS ativo
            FROM bens_contratados bc
            JOIN locais l ON l.id = bc.local_id
            JOIN setores s ON s.id = bc.setor_id
            WHERE ($1 = '' OR bc.codigo ILIKE '%' || $1 || '%')
              AND ($2 = '' OR bc.produto = $2)
              AND ($3 = '' OR bc.local_id = $3::integer)
              AND ($4 = '' OR bc.setor_id = $4::integer)
              AND ($5 = '' OR bc.tipo_equipamento = $5)
              AND ($6 = 'todos' OR COALESCE(bc.ativo, TRUE) = ($6 = 'ativos'))
            ORDER BY bc.produto, bc.codigo
        `, [String(busca), String(produto), String(local_id), String(setor_id), String(tipo_equipamento), String(req.query.status || 'ativos')]);
        res.json(result.rows);
    } catch (err) {
        res.status(500).json({ error: 'Não foi possível listar os bens contratados.' });
    }
});

router.post('/', async (req, res) => {
    const { codigo, produto, local_id, setor_id, tipo_equipamento = null } = req.body;
    const cod = String(codigo || '').trim();
    if (!cod || !['CPU', 'MONITOR'].includes(produto) || !local_id || !setor_id || (tipo_equipamento && !['Tipo 1', 'Tipo 2', 'Tipo 3'].includes(tipo_equipamento))) {
        return res.status(400).json({ error: 'Informe código, produto, local e setor.' });
    }
    try {
        if (!(await validarLocalSetor(local_id, setor_id))) {
            return res.status(400).json({ error: 'O setor selecionado não pertence ao local informado.' });
        }
        const result = await db.query(
            `INSERT INTO bens_contratados (codigo, produto, local_id, setor_id, tipo_equipamento)
             VALUES ($1, $2, $3, $4, $5)
             RETURNING id, codigo, produto, tipo_equipamento, local_id, setor_id, ativo`,
            [cod, produto, local_id, setor_id, tipo_equipamento || null]
        );
        res.status(201).json(result.rows[0]);
    } catch (err) {
        if (err.code === '23505') return res.status(409).json({ error: 'Já existe um bem contratado com este código.' });
        res.status(500).json({ error: 'Não foi possível cadastrar o bem contratado.' });
    }
});

router.put('/:id', async (req, res) => {
    const { codigo, produto, local_id, setor_id, tipo_equipamento = null } = req.body;
    const cod = String(codigo || '').trim();
    if (!cod || !['CPU', 'MONITOR'].includes(produto) || !local_id || !setor_id || (tipo_equipamento && !['Tipo 1', 'Tipo 2', 'Tipo 3'].includes(tipo_equipamento))) {
        return res.status(400).json({ error: 'Informe código, produto, local e setor.' });
    }
    try {
        if (!(await validarLocalSetor(local_id, setor_id))) {
            return res.status(400).json({ error: 'O setor selecionado não pertence ao local informado.' });
        }
        const result = await db.query(
            `UPDATE bens_contratados
             SET codigo = $1, produto = $2, local_id = $3, setor_id = $4, tipo_equipamento = $5
             WHERE id = $6
             RETURNING id, codigo, produto, tipo_equipamento, local_id, setor_id, ativo`,
            [cod, produto, local_id, setor_id, tipo_equipamento || null, req.params.id]
        );
        if (!result.rowCount) return res.status(404).json({ error: 'Bem contratado não encontrado.' });
        res.json(result.rows[0]);
    } catch (err) {
        if (err.code === '23505') return res.status(409).json({ error: 'Já existe um bem contratado com este código.' });
        res.status(500).json({ error: 'Não foi possível atualizar o bem contratado.' });
    }
});

router.patch('/:id/status', async (req, res) => {
    const ativo = req.body.ativo;
    if (typeof ativo !== 'boolean') return res.status(400).json({ error: 'Informe ativo como verdadeiro ou falso.' });
    let client;
    try {
        client = await db.pool.connect();
        await client.query('BEGIN');
        const result = await client.query(
            `UPDATE bens_contratados
             SET ativo = $1,
                 inativado_em = CASE WHEN $1 THEN inativado_em ELSE NOW() END,
                 inativado_por = CASE WHEN $1 THEN inativado_por ELSE $2 END
             WHERE id = $3
             RETURNING id, ativo`,
            [ativo, req.userId, req.params.id]
        );
        if (!result.rowCount) {
            await client.query('ROLLBACK');
            return res.status(404).json({ error: 'Bem contratado não encontrado.' });
        }
        await client.query(
            `INSERT INTO bens_contratados_historico_status (bem_contratado_id, ativo, alterado_por)
             VALUES ($1, $2, $3)`,
            [req.params.id, ativo, req.userId]
        );
        await client.query('COMMIT');
        res.json(result.rows[0]);
    } catch (err) {
        if (client) await client.query('ROLLBACK').catch(() => {});
        res.status(500).json({ error: 'Não foi possível alterar a situação do bem contratado.' });
    } finally {
        if (client) client.release();
    }
});

module.exports = router;
